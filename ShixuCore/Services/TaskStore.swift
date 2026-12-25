import Foundation
import Observation
import SwiftData

/// The app's single source of truth for SwiftData objects.
///
/// SwiftData's `@Query` does not observe writes made by a widget extension in another
/// process, so the app reads through this store. It reloads from a fresh `ModelContext`
/// when the app becomes active or the widget posts a change notification.
@MainActor
@Observable
public final class TaskStore {
    public private(set) var tasks: [TaskItem] = []
    public private(set) var lists: [TaskList] = []
    public private(set) var revision: Int = 0
    public var lastError: String?

    @ObservationIgnored private var container: ModelContainer
    @ObservationIgnored private var context: ModelContext
    @ObservationIgnored private var pendingSaveTask: Task<Void, Never>?
    @ObservationIgnored private let defaults: UserDefaults?
    @ObservationIgnored private let calendar: Calendar

    public init(
        container: ModelContainer,
        defaults: UserDefaults? = nil,
        seedSamples: Bool = false,
        now: Date = .now,
        calendar: Calendar = .current
    ) {
        self.container = container
        self.context = ModelContext(container)
        self.context.autosaveEnabled = false
        self.defaults = defaults
        self.calendar = calendar

        loadFromContext()
        ensureInbox()
        if context.hasChanges { flush() }
        if seedSamples {
            seedSamplesIfNeeded(now: now)
        }
    }

    // MARK: Lookup

    public var rootTasks: [TaskItem] {
        tasks.filter { $0.parent == nil }
    }

    public var inbox: TaskList? {
        lists.first(where: \.isInbox) ?? lists.first
    }

    public func task(id: UUID) -> TaskItem? {
        tasks.first(where: { $0.id == id })
    }

    public func list(id: UUID) -> TaskList? {
        lists.first(where: { $0.id == id })
    }

    public func children(of task: TaskItem) -> [TaskItem] {
        tasks.filter { $0.parent?.id == task.id }.sorted { lhs, rhs in
            if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }

    // MARK: Synchronisation

    /// Called on every text or date edit. Saves once the burst of edits settles.
    public func noteEditing() {
        pendingSaveTask?.cancel()
        pendingSaveTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(nanoseconds: 320_000_000)
            } catch {
                return
            }
            guard let self, !Task.isCancelled else { return }
            self.pendingSaveTask = nil
            self.flush()
        }
    }

    public func flush() {
        pendingSaveTask?.cancel()
        pendingSaveTask = nil
        guard context.hasChanges else { return }
        do {
            try context.save()
            lastError = nil
            revision &+= 1
        } catch {
            lastError = "保存失败：\(error.localizedDescription)"
        }
    }

    /// Discards the stale in-memory object graph and reads committed rows from disk.
    public func reloadFromDisk() {
        flush()
        let newContext = ModelContext(container)
        newContext.autosaveEnabled = false
        do {
            let fetched = try SharedStore.fetchAll(in: newContext)
            context = newContext
            tasks = fetched.tasks
            lists = fetched.lists
            ensureInbox()
            lastError = nil
            revision &+= 1
        } catch {
            lastError = "读取本地数据失败：\(error.localizedDescription)"
        }
    }

    private func loadFromContext() {
        do {
            let fetched = try SharedStore.fetchAll(in: context)
            tasks = fetched.tasks
            lists = fetched.lists
            lastError = nil
        } catch {
            lastError = "读取本地数据失败：\(error.localizedDescription)"
        }
    }

    private func ensureInbox() {
        if lists.isEmpty {
            let inbox = TaskList(
                name: "收集箱",
                color: .ink,
                isInbox: true,
                sortOrder: 0,
                createdAt: .now
            )
            context.insert(inbox)
            lists = [inbox]
        } else if !lists.contains(where: \.isInbox) {
            lists[0].isInbox = true
        }
        sortLists()
    }

    private func sortLists() {
        lists.sort { lhs, rhs in
            if lhs.sortOrder != rhs.sortOrder { return lhs.sortOrder < rhs.sortOrder }
            if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }

    // MARK: Tasks

    @discardableResult
    public func createRootTask(
        title: String,
        notes: String = "",
        listID: UUID? = nil,
        dueDate: Date? = nil,
        dueHasTime: Bool = false,
        reminderDate: Date? = nil,
        priority: TaskPriority = .none,
        now: Date = .now
    ) -> TaskItem? {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { return nil }
        let targetList = lists.first(where: { $0.id == listID }) ?? inbox
        let normalizedDue = dueDate.map {
            TaskMutations.normalizedDueDate($0, hasTime: dueHasTime, calendar: calendar)
        }
        let normalizedReminder = reminderDate.map {
            TaskMutations.normalizedReminderDate($0, calendar: calendar)
        }
        let item = TaskItem(
            title: cleanTitle,
            notes: notes,
            createdAt: now,
            dueDate: normalizedDue,
            dueHasTime: normalizedDue != nil && dueHasTime,
            reminderDate: normalizedReminder,
            priority: priority,
            list: targetList
        )
        context.insert(item)
        tasks.append(item)
        flush()
        return item
    }

    @discardableResult
    public func createSubtask(in parent: TaskItem, title: String, now: Date = .now) -> TaskItem? {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { return nil }
        TaskMutations.reopenForNewSubtask(parent)
        let child = TaskItem(
            title: cleanTitle,
            notes: "",
            createdAt: now,
            list: parent.list,
            parent: parent
        )
        context.insert(child)
        tasks.append(child)
        flush()
        return child
    }

    public func toggleCompletion(_ task: TaskItem, now: Date = .now) {
        TaskMutations.toggleCompletion(task, now: now)
        flush()
    }

    public func setCompletion(_ task: TaskItem, to completed: Bool, now: Date = .now) {
        TaskMutations.setCompletion(task, to: completed, now: now)
        flush()
    }

    public func setPriority(_ task: TaskItem, _ priority: TaskPriority) {
        task.priority = priority
        flush()
    }

    public func move(_ task: TaskItem, to list: TaskList) {
        var stack = [task]
        while let item = stack.popLast() {
            item.list = list
            stack.append(contentsOf: item.subtasks)
        }
        flush()
    }

    public func setDueDate(_ task: TaskItem, date: Date?, hasTime: Bool) {
        guard let date else {
            task.dueDate = nil
            task.dueHasTime = false
            flush()
            return
        }
        task.dueDate = TaskMutations.normalizedDueDate(date, hasTime: hasTime, calendar: calendar)
        task.dueHasTime = hasTime
        flush()
    }

    public func setReminderDate(_ task: TaskItem, date: Date?) {
        task.reminderDate = date.map { TaskMutations.normalizedReminderDate($0, calendar: calendar) }
        flush()
    }

    public func delete(_ task: TaskItem) {
        var removed = Set<UUID>()
        var stack = [task]
        while let item = stack.popLast() {
            removed.insert(item.id)
            stack.append(contentsOf: item.subtasks)
        }
        context.delete(task)
        tasks.removeAll { removed.contains($0.id) }
        flush()
    }

    // MARK: Lists

    @discardableResult
    public func createList(name: String, color: ListColor, now: Date = .now) -> TaskList? {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return nil }
        let nextOrder = (lists.map(\.sortOrder).max() ?? 0) + 1
        let list = TaskList(
            name: cleanName,
            color: color,
            isInbox: false,
            sortOrder: nextOrder,
            createdAt: now
        )
        context.insert(list)
        lists.append(list)
        sortLists()
        flush()
        return list
    }

    public func updateList(_ list: TaskList, name: String, color: ListColor) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return }
        list.name = cleanName
        list.color = color
        flush()
    }

    public func deleteList(_ list: TaskList) {
        guard !list.isInbox, lists.count > 1 else { return }
        let target = inbox ?? lists.first(where: { $0.id != list.id })
        for item in tasks where item.list?.id == list.id {
            item.list = target
        }
        context.delete(list)
        lists.removeAll { $0.id == list.id }
        sortLists()
        flush()
    }

    // MARK: Sample data

    private func seedSamplesIfNeeded(now: Date) {
        let key = ShixuIdentifiers.sampleSeedKey
        if defaults?.bool(forKey: key) == true { return }
        defer { defaults?.set(true, forKey: key) }

        // Never overwrite a store that the person has already made their own.
        guard tasks.isEmpty, !lists.contains(where: { !$0.isInbox }) else { return }
        guard let inbox = inbox else { return }

        let work = insertSeedList(name: "工作", color: .slate, sortOrder: max(inbox.sortOrder, 0) + 1)
        let life = insertSeedList(name: "生活", color: .stone, sortOrder: max(inbox.sortOrder, 0) + 2)
        let ideas = insertSeedList(name: "想法", color: .mist, sortOrder: max(inbox.sortOrder, 0) + 3)

        // A 17:30 task is used when there is still enough of today left; otherwise
        // it rolls gently into tomorrow so a first launch at midnight still feels sensible.
        let reportDue = sensibleTodaySlot(
            now: now,
            preferredHour: 17,
            preferredMinute: 30,
            fallbackTomorrowHour: 9,
            fallbackTomorrowMinute: 30
        )
        let reportReminder = reportDue.addingTimeInterval(-30 * 60)
        let report = TaskItem(
            title: "整理本周进展，写下下周的三件要事",
            notes: "把已完成、正在推进和需要支持的事项分开写，周报会更好读。",
            createdAt: now.addingTimeInterval(-7200),
            dueDate: reportDue,
            dueHasTime: true,
            reminderDate: reportReminder > now.addingTimeInterval(120) ? reportReminder : nil,
            priority: .high,
            list: work
        )
        insertSeedTask(report)
        let reportSteps: [(String, Bool)] = [
            ("收齐设计与研发的进展", true),
            ("标出两个最大的风险", false),
            ("发出周报", false)
        ]
        for (index, step) in reportSteps.enumerated() {
            let child = TaskItem(
                title: step.0,
                createdAt: now.addingTimeInterval(TimeInterval(-7000 + index * 60)),
                isCompleted: step.1,
                completedAt: step.1 ? now.addingTimeInterval(-1800) : nil,
                list: work,
                parent: report
            )
            insertSeedTask(child)
        }

        let dentistDue = sensibleTodaySlot(
            now: now,
            preferredHour: 19,
            preferredMinute: 0,
            fallbackTomorrowHour: 11,
            fallbackTomorrowMinute: 0
        )
        let dentistReminder = dentistDue.addingTimeInterval(-15 * 60)
        let dentist = TaskItem(
            title: "预约周末的牙科检查",
            notes: "洗牙快一年了，顺便问问是否需要拍片。",
            createdAt: now.addingTimeInterval(-6500),
            dueDate: dentistDue,
            dueHasTime: true,
            reminderDate: dentistReminder > now.addingTimeInterval(120) ? dentistReminder : nil,
            list: life
        )
        insertSeedTask(dentist)

        let call = TaskItem(
            title: "给妈妈打个电话",
            notes: "",
            createdAt: now.addingTimeInterval(-6000),
            dueDate: calendar.startOfDay(for: now),
            dueHasTime: false,
            list: life
        )
        insertSeedTask(call)

        let yesterday = calendar.date(byAdding: .day, value: -1, to: now) ?? now
        let domain = TaskItem(
            title: "续订团队使用的域名",
            notes: "域名控制台里打开自动续费，别等到最后一天。",
            createdAt: now.addingTimeInterval(-86_400),
            dueDate: TaskDateText.date(onDayOf: yesterday, hour: 10, calendar: calendar),
            dueHasTime: true,
            priority: .high,
            list: work
        )
        insertSeedTask(domain)

        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now
        let reading = TaskItem(
            title: "把《置身事内》最后两章读完",
            notes: "",
            createdAt: now.addingTimeInterval(-5400),
            dueDate: calendar.startOfDay(for: tomorrow),
            dueHasTime: false,
            reminderDate: TaskDateText.date(onDayOf: tomorrow, hour: 9, calendar: calendar),
            priority: .low,
            list: life
        )
        insertSeedTask(reading)

        let trip = TaskItem(
            title: "只为好玩：计划一次周末短途散步",
            notes: "不用排得很满，找一条没走过的路。",
            createdAt: now.addingTimeInterval(-5000),
            list: ideas
        )
        insertSeedTask(trip)

        let walk = TaskItem(
            title: "晨间散步 20 分钟",
            notes: "",
            createdAt: now.addingTimeInterval(-3600),
            dueDate: calendar.startOfDay(for: now),
            dueHasTime: false,
            isCompleted: true,
            completedAt: now.addingTimeInterval(-1500),
            list: life
        )
        insertSeedTask(walk)

        flush()
    }

    private func insertSeedList(name: String, color: ListColor, sortOrder: Int) -> TaskList {
        let list = TaskList(name: name, color: color, sortOrder: sortOrder, createdAt: .now)
        context.insert(list)
        lists.append(list)
        sortLists()
        return list
    }

    private func insertSeedTask(_ task: TaskItem) {
        context.insert(task)
        tasks.append(task)
    }

    private func sensibleTodaySlot(
        now: Date,
        preferredHour: Int,
        preferredMinute: Int,
        fallbackTomorrowHour: Int,
        fallbackTomorrowMinute: Int
    ) -> Date {
        let preferred = calendar.date(bySettingHour: preferredHour, minute: preferredMinute, second: 0, of: now) ?? now
        if preferred.timeIntervalSince(now) >= 20 * 60 {
            return preferred
        }
        if let late = calendar.date(bySettingHour: 23, minute: 45, second: 0, of: now),
           late.timeIntervalSince(now) >= 20 * 60 {
            return late
        }
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now
        return calendar.date(bySettingHour: fallbackTomorrowHour, minute: fallbackTomorrowMinute, second: 0, of: tomorrow) ?? tomorrow
    }
}
