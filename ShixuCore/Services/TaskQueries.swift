import Foundation
import SwiftData

public enum SmartView: String, CaseIterable, Identifiable, Hashable, Sendable {
    case today
    case upcoming
    case all
    case completed

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .today: "今天"
        case .upcoming: "即将到来"
        case .all: "全部任务"
        case .completed: "已完成"
        }
    }

    public var symbolName: String {
        switch self {
        case .today: "sun.max"
        case .upcoming: "calendar"
        case .all: "square.stack"
        case .completed: "checkmark.circle"
        }
    }
}

public enum SidebarScope: Hashable, Sendable {
    case smart(SmartView)
    case list(UUID)
}

public enum TaskSectionTone: Hashable, Sendable {
    case overdue
    case today
    case upcoming
    case unscheduled
    case completed
    case plain
}

public struct TaskSection: Identifiable {
    public let id: String
    public let title: String
    public let tasks: [TaskItem]
    public let tone: TaskSectionTone
    public let isInitiallyExpanded: Bool

    public init(
        id: String,
        title: String,
        tasks: [TaskItem],
        tone: TaskSectionTone = .plain,
        isInitiallyExpanded: Bool = true
    ) {
        self.id = id
        self.title = title
        self.tasks = tasks
        self.tone = tone
        self.isInitiallyExpanded = isInitiallyExpanded
    }
}

public struct SidebarCounts: Equatable, Sendable {
    public var today: Int
    public var upcoming: Int
    public var all: Int
    public var completed: Int
    public var lists: [UUID: Int]

    public init(today: Int = 0, upcoming: Int = 0, all: Int = 0, completed: Int = 0, lists: [UUID: Int] = [:]) {
        self.today = today
        self.upcoming = upcoming
        self.all = all
        self.completed = completed
        self.lists = lists
    }

    public func count(for scope: SidebarScope) -> Int {
        switch scope {
        case .smart(.today): today
        case .smart(.upcoming): upcoming
        case .smart(.all): all
        case .smart(.completed): completed
        case .list(let id): lists[id] ?? 0
        }
    }
}

public enum TaskQueries {
    public static func roots(in tasks: [TaskItem]) -> [TaskItem] {
        tasks.filter { $0.parent == nil }
    }

    public static func counts(
        allTasks: [TaskItem],
        lists: [TaskList],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> SidebarCounts {
        let top = roots(in: allTasks)
        let active = top.filter { !$0.isCompleted }
        let today = active.filter { task in
            guard let due = task.dueDate else { return false }
            return calendar.isDate(due, inSameDayAs: now)
                || TaskDateText.isOverdue(dueDate: due, hasTime: task.dueHasTime, now: now, calendar: calendar)
        }
        let upcoming = active.filter { task in
            guard let due = task.dueDate else { return false }
            return calendar.startOfDay(for: due) > calendar.startOfDay(for: now)
        }
        var listCounts: [UUID: Int] = [:]
        for list in lists {
            listCounts[list.id] = active.filter { $0.list?.id == list.id }.count
        }
        return SidebarCounts(
            today: today.count,
            upcoming: upcoming.count,
            all: active.count,
            completed: top.filter(\.isCompleted).count,
            lists: listCounts
        )
    }

    public static func sections(
        scope: SidebarScope,
        allTasks: [TaskItem],
        lists: [TaskList],
        now: Date = .now,
        calendar: Calendar = .current,
        search: String = ""
    ) -> [TaskSection] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        if !query.isEmpty {
            return searchSections(allTasks: allTasks, query: query, now: now, calendar: calendar)
        }

        switch scope {
        case .smart(.today):
            return todaySections(allTasks: allTasks, now: now, calendar: calendar)
        case .smart(.upcoming):
            return upcomingSections(allTasks: allTasks, now: now, calendar: calendar)
        case .smart(.all):
            return allSections(allTasks: allTasks, now: now, calendar: calendar)
        case .smart(.completed):
            return completedSections(allTasks: allTasks, now: now, calendar: calendar)
        case .list(let id):
            return listSections(listID: id, allTasks: allTasks, now: now, calendar: calendar)
        }
    }

    // MARK: Individual views

    private static func todaySections(allTasks: [TaskItem], now: Date, calendar: Calendar) -> [TaskSection] {
        let top = roots(in: allTasks)
        let overdue = top
            .filter { !$0.isCompleted && TaskDateText.isOverdue($0, now: now, calendar: calendar) }
            .sorted { activeSort($0, $1, now: now) }
        let today = top
            .filter { task in
                guard !task.isCompleted, let due = task.dueDate else { return false }
                return calendar.isDate(due, inSameDayAs: now)
                    && !TaskDateText.isOverdue(task, now: now, calendar: calendar)
            }
            .sorted { activeSort($0, $1, now: now) }
        let completedToday = top
            .filter { task in
                guard task.isCompleted, let completedAt = task.completedAt else { return false }
                return calendar.isDate(completedAt, inSameDayAs: now)
            }
            .sorted { completionSort($0, $1) }

        var sections: [TaskSection] = []
        if !overdue.isEmpty {
            sections.append(TaskSection(
                id: "today.overdue",
                title: "已逾期",
                tasks: overdue,
                tone: .overdue
            ))
        }
        if !today.isEmpty {
            sections.append(TaskSection(
                id: "today.active",
                title: overdue.isEmpty ? "待完成" : "今天",
                tasks: today,
                tone: .today
            ))
        }
        if !completedToday.isEmpty {
            sections.append(TaskSection(
                id: "today.completed",
                title: "今天已完成",
                tasks: completedToday,
                tone: .completed,
                isInitiallyExpanded: false
            ))
        }
        return sections
    }

    private static func upcomingSections(allTasks: [TaskItem], now: Date, calendar: Calendar) -> [TaskSection] {
        let top = roots(in: allTasks)
        let upcoming = top.filter { task in
            guard !task.isCompleted, let due = task.dueDate else { return false }
            return calendar.startOfDay(for: due) > calendar.startOfDay(for: now)
        }
        let grouped = Dictionary(grouping: upcoming) { calendar.startOfDay(for: $0.dueDate ?? $0.createdAt) }
        return grouped.keys.sorted().compactMap { day in
            guard let tasks = grouped[day], !tasks.isEmpty else { return nil }
            return TaskSection(
                id: "upcoming.\(Int(day.timeIntervalSince1970))",
                title: TaskDateText.dayLabel(for: day, relativeTo: now, calendar: calendar),
                tasks: tasks.sorted { activeSort($0, $1, now: now) },
                tone: .upcoming
            )
        }
    }

    private static func allSections(allTasks: [TaskItem], now: Date, calendar: Calendar) -> [TaskSection] {
        let top = roots(in: allTasks).filter { !$0.isCompleted }
        let overdue = top
            .filter { TaskDateText.isOverdue($0, now: now, calendar: calendar) }
            .sorted { activeSort($0, $1, now: now) }
        let today = top
            .filter { task in
                guard let due = task.dueDate else { return false }
                return calendar.isDate(due, inSameDayAs: now) && !TaskDateText.isOverdue(task, now: now, calendar: calendar)
            }
            .sorted { activeSort($0, $1, now: now) }
        let upcoming = top
            .filter { task in
                guard let due = task.dueDate else { return false }
                return calendar.startOfDay(for: due) > calendar.startOfDay(for: now)
            }
            .sorted { activeSort($0, $1, now: now) }
        let unscheduled = top
            .filter { $0.dueDate == nil }
            .sorted { activeSort($0, $1, now: now) }

        var sections: [TaskSection] = []
        if !overdue.isEmpty {
            sections.append(TaskSection(id: "all.overdue", title: "已逾期", tasks: overdue, tone: .overdue))
        }
        if !today.isEmpty {
            sections.append(TaskSection(id: "all.today", title: "今天", tasks: today, tone: .today))
        }
        if !upcoming.isEmpty {
            sections.append(TaskSection(id: "all.upcoming", title: "接下来", tasks: upcoming, tone: .upcoming))
        }
        if !unscheduled.isEmpty {
            sections.append(TaskSection(id: "all.unscheduled", title: "未安排", tasks: unscheduled, tone: .unscheduled))
        }
        return sections
    }

    private static func completedSections(allTasks: [TaskItem], now: Date, calendar: Calendar) -> [TaskSection] {
        let completed = roots(in: allTasks).filter(\.isCompleted)
        let grouped = Dictionary(grouping: completed) { task in
            calendar.startOfDay(for: task.completedAt ?? task.createdAt)
        }
        return grouped.keys.sorted(by: >).compactMap { day in
            guard let tasks = grouped[day], !tasks.isEmpty else { return nil }
            return TaskSection(
                id: "completed.\(Int(day.timeIntervalSince1970))",
                title: TaskDateText.dayLabel(for: day, relativeTo: now, calendar: calendar),
                tasks: tasks.sorted { completionSort($0, $1) },
                tone: .completed
            )
        }
    }

    private static func listSections(listID: UUID, allTasks: [TaskItem], now: Date, calendar: Calendar) -> [TaskSection] {
        let filtered = roots(in: allTasks).filter { $0.list?.id == listID }
        let active = filtered
            .filter { !$0.isCompleted }
            .sorted { activeSort($0, $1, now: now) }
        let completed = filtered
            .filter(\.isCompleted)
            .sorted { completionSort($0, $1) }
        var sections: [TaskSection] = []
        if !active.isEmpty {
            sections.append(TaskSection(id: "list.\(listID.uuidString).active", title: "待完成", tasks: active))
        }
        if !completed.isEmpty {
            sections.append(TaskSection(
                id: "list.\(listID.uuidString).completed",
                title: "已完成",
                tasks: completed,
                tone: .completed,
                isInitiallyExpanded: false
            ))
        }
        return sections
    }

    private static func searchSections(
        allTasks: [TaskItem],
        query: String,
        now: Date,
        calendar: Calendar
    ) -> [TaskSection] {
        let matches = roots(in: allTasks).filter { rootMatches($0, query: query) }
        let sorted = matches.sorted { lhs, rhs in
            if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
            return activeSort(lhs, rhs, now: now)
        }
        guard !sorted.isEmpty else { return [] }
        return [TaskSection(id: "search", title: "搜索结果", tasks: sorted)]
    }

    private static func rootMatches(_ root: TaskItem, query: String) -> Bool {
        var stack = [root]
        while let item = stack.popLast() {
            if item.title.localizedCaseInsensitiveContains(query)
                || item.notes.localizedCaseInsensitiveContains(query) {
                return true
            }
            stack.append(contentsOf: item.subtasks)
        }
        return false
    }

    // MARK: Sorting

    private static func activeSort(_ lhs: TaskItem, _ rhs: TaskItem, now: Date) -> Bool {
        switch (lhs.dueDate, rhs.dueDate) {
        case let (left?, right?) where left != right:
            return left < right
        case (nil, .some):
            return false
        case (.some, nil):
            return true
        default:
            break
        }
        if lhs.priorityRaw != rhs.priorityRaw { return lhs.priorityRaw > rhs.priorityRaw }
        if lhs.createdAt != rhs.createdAt { return lhs.createdAt > rhs.createdAt }
        return lhs.id.uuidString < rhs.id.uuidString
    }

    private static func completionSort(_ lhs: TaskItem, _ rhs: TaskItem) -> Bool {
        let left = lhs.completedAt ?? lhs.createdAt
        let right = rhs.completedAt ?? rhs.createdAt
        if left != right { return left > right }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}
