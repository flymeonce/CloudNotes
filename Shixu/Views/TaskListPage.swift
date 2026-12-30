import SwiftUI
import ShixuCore

struct TaskListPage: View {
    let scope: SidebarScope

    @Environment(TaskStore.self) private var store
    @Environment(AppRouter.self) private var router

    @State private var now = Date.now
    @State private var quickAddText = ""
    @FocusState private var quickAddFocused: Bool

    private let calendar = Calendar.current

    private var trimmedSearch: String {
        router.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isSearching: Bool {
        !trimmedSearch.isEmpty
    }

    private var sections: [TaskSection] {
        TaskQueries.sections(
            scope: scope,
            allTasks: store.tasks,
            lists: store.lists,
            now: now,
            calendar: calendar,
            search: router.searchText
        )
    }

    private var allSectionTasksCount: Int {
        sections.reduce(0) { $0 + $1.tasks.count }
    }

    private var doneTodayCount: Int {
        sections.filter { $0.tone == .completed }.reduce(0) { $0 + $1.tasks.count }
    }

    private var activeTodayCount: Int {
        allSectionTasksCount - doneTodayCount
    }

    private var isTodayScope: Bool {
        scope == .smart(.today)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 0) {
                    pageHeader

                    if isTodayScope && !isSearching {
                        DayRibbonView(
                            timedTasks: todayDueTasks.filter(\.dueHasTime),
                            allDayTasks: todayDueTasks.filter { !$0.dueHasTime },
                            now: now,
                            onSelect: { router.openTask($0.id) }
                        )
                        .padding(.top, 18)
                    }

                    if showsQuickAdd {
                        quickAddBar
                            .padding(.top, 16)
                    }

                    if sections.isEmpty {
                        emptyState
                            .padding(.top, 34)
                            .frame(maxWidth: .infinity)
                    } else {
                        LazyVStack(alignment: .leading, spacing: 22) {
                            ForEach(sections) { section in
                                TaskSectionView(
                                    section: section,
                                    now: now,
                                    onRequestDelete: { task in
                                        router.requestDeletion(of: task)
                                    }
                                )
                            }
                        }
                        .padding(.top, 22)
                    }
                }
                .frame(maxWidth: 880, alignment: .leading)
                .padding(.horizontal, 30)
                .padding(.top, 8)
                .padding(.bottom, 48)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.automatic)
            .background(Color.shixuPaper)
            .onChange(of: router.selectedTaskID) { _, id in
                guard let id, sections.contains(where: { section in
                    section.tasks.contains(where: { $0.id == id })
                }) else { return }
                DispatchQueue.main.async {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        proxy.scrollTo(id, anchor: .center)
                    }
                }
            }
        }
        .task {
            now = .now
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 30_000_000_000)
                guard !Task.isCancelled else { break }
                now = .now
            }
        }
    }

    // MARK: Header

    private var pageHeader: some View {
        let info = headerInfo
        let todayTotal = allSectionTasksCount
        return HStack(alignment: .bottom, spacing: 18) {
            VStack(alignment: .leading, spacing: 7) {
                Text(info.kicker)
                    .font(.shixuUI(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color.shixuInkSecondary)
                Text(info.title)
                    .font(.shixuDisplay(size: 42, weight: .semibold))
                    .foregroundStyle(Color.shixuInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                Text(info.subtitle)
                    .font(.shixuUI(size: 13))
                    .foregroundStyle(Color.shixuInkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 10)
            if isTodayScope && !isSearching && todayTotal > 0 {
                TodayProgressMark(done: doneTodayCount, total: todayTotal)
                    .padding(.bottom, 4)
            }
        }
        .padding(.top, 8)
    }

    private var headerInfo: (kicker: String, title: String, subtitle: String) {
        if isSearching {
            let count = allSectionTasksCount
            return (
                "在所有任务中",
                "搜索",
                count == 0
                    ? "没有找到与「\(trimmedSearch)」有关的任务。"
                    : "\(count) 项与「\(trimmedSearch)」有关。"
            )
        }

        switch scope {
        case .smart(.today):
            let overdueCount = sections.filter { $0.tone == .overdue }.reduce(0) { $0 + $1.tasks.count }
            let subtitle: String
            if allSectionTasksCount == 0 {
                subtitle = "今天没有排定的事，给自己留一点空白。"
            } else if activeTodayCount == 0 {
                subtitle = "今天安排的事都完成了。"
            } else if overdueCount > 0 {
                subtitle = "\(activeTodayCount) 项待完成，其中 \(overdueCount) 项已逾期。"
            } else {
                subtitle = "\(activeTodayCount) 项待完成，慢慢来。"
            }
            return (TaskDateText.fullDate(now, calendar: calendar), "今天", subtitle)

        case .smart(.upcoming):
            let count = allSectionTasksCount
            return (
                "向前看",
                "即将到来",
                count == 0 ? "前方的日子还空着。" : "\(count) 项安排在接下来的日子。"
            )

        case .smart(.all):
            let count = allSectionTasksCount
            return (
                "我的时间",
                "全部任务",
                count == 0 ? "还没有待完成的任务。" : "\(count) 项未完成，按截止时间排好。"
            )

        case .smart(.completed):
            let count = allSectionTasksCount
            return (
                "做过的事",
                "已完成",
                count == 0 ? "完成的事，会收在这里。" : "已经完成 \(count) 项。"
            )

        case .list(let id):
            let list = store.list(id: id)
            let active = sections.filter { $0.tone != .completed }.reduce(0) { $0 + $1.tasks.count }
            let done = sections.filter { $0.tone == .completed }.reduce(0) { $0 + $1.tasks.count }
            let subtitle: String
            if list != nil {
                if active == 0 && done == 0 {
                    subtitle = "这个清单还是空的。"
                } else if active == 0 {
                    subtitle = "清单里 \(done) 项都已完成。"
                } else {
                    subtitle = "\(active) 项待完成，\(done) 项已完成。"
                }
            } else {
                subtitle = "这个清单已经不存在了。"
            }
            return ("清单", list?.name ?? "清单", subtitle)
        }
    }

    // MARK: Today ribbon source

    private var todayDueTasks: [TaskItem] {
        store.rootTasks.filter { task in
            guard let due = task.dueDate else { return false }
            return calendar.isDate(due, inSameDayAs: now)
        }
        .sorted { lhs, rhs in
            let left = lhs.dueDate ?? .distantFuture
            let right = rhs.dueDate ?? .distantFuture
            if left != right { return left < right }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }

    // MARK: Quick add

    private var showsQuickAdd: Bool {
        !isSearching && scope != .smart(.completed)
    }

    private var quickAddPlaceholder: String {
        switch scope {
        case .smart(.today): "添加今天要做的事，按回车保存"
        case .smart(.upcoming): "添加明天的事，按回车保存"
        case .smart(.all): "记下一件事，按回车保存"
        case .smart(.completed): "记下一件事"
        case .list(let id): "添加到「\(store.list(id: id)?.name ?? "收集箱")」，按回车保存"
        }
    }

    private var quickAddBar: some View {
        HStack(spacing: 9) {
            Image(systemName: "plus")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(quickAddFocused ? Color.shixuBrand : Color.shixuInkTertiary)
                .frame(width: 18)

            TextField(quickAddPlaceholder, text: $quickAddText)
                .textFieldStyle(.plain)
                .font(.shixuUI(size: 13.5))
                .foregroundStyle(Color.shixuInk)
                .focused($quickAddFocused)
                .onSubmit(submitQuickAdd)

            Button("添加") {
                submitQuickAdd()
            }
            .buttonStyle(ShixuChipButtonStyle(isSelected: !quickAddText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
            .disabled(quickAddText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityHint("添加任务")
        }
        .padding(.horizontal, 13)
        .frame(height: 42)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.shixuPaperRaised)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(quickAddFocused ? Color.shixuBrand : Color.shixuHairline, lineWidth: quickAddFocused ? 1.5 : 1)
                )
        )
        .animation(.easeOut(duration: 0.14), value: quickAddFocused)
    }

    private func submitQuickAdd() {
        let title = quickAddText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        let calendar = Calendar.current
        let (listID, dueDate): (UUID?, Date?) = {
            switch scope {
            case .smart(.today):
                return (store.inbox?.id, calendar.startOfDay(for: now))
            case .smart(.upcoming):
                let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
                return (store.inbox?.id, tomorrow)
            case .smart(.all), .smart(.completed):
                return (store.inbox?.id, nil)
            case .list(let id):
                return (id, nil)
            }
        }()
        withAnimation(.snappy(duration: 0.24)) {
            _ = store.createRootTask(
                title: title,
                listID: listID,
                dueDate: dueDate,
                dueHasTime: false,
                now: now
            )
            quickAddText = ""
        }
        quickAddFocused = true
    }

    // MARK: Empty state

    private var emptyState: some View {
        let copy = emptyCopy
        let tint: Color = {
            if case .list(let id) = scope, let list = store.list(id: id) { return list.color.color }
            return .shixuBrand
        }()
        return VStack(spacing: 0) {
            EmptyStateArtwork(tint: tint)
            Text(copy.title)
                .font(.shixuDisplay(size: 22, weight: .semibold))
                .foregroundStyle(Color.shixuInk)
                .padding(.top, 18)
            Text(copy.message)
                .font(.shixuUI(size: 13))
                .foregroundStyle(Color.shixuInkSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .frame(maxWidth: 360)
                .padding(.top, 6)
        }
        .padding(.vertical, 22)
    }

    private var emptyCopy: (title: String, message: String) {
        if isSearching {
            return ("没有找到相关任务", "换个关键词，或清空右上角的搜索。")
        }
        switch scope {
        case .smart(.today):
            return ("今天很轻", "没有排定的事。从上面记下一件想做的事，或者只是享受一段空白。")
        case .smart(.upcoming):
            return ("未来还空着", "想安排点什么，就从上面的输入框开始。")
        case .smart(.all):
            return ("还没有待完成的任务", "从上面记下第一件事；它会安静地待在这里。")
        case .smart(.completed):
            return ("还没有完成的任务", "完成一件事之后，它会出现在这里。")
        case .list(let id):
            if let list = store.list(id: id) {
                return ("「\(list.name)」还是空的", "从上面添加这个清单里的第一件事。")
            }
            return ("清单不存在", "回到侧边栏，选一个还在的清单。")
        }
    }
}

private struct TodayProgressMark: View {
    let done: Int
    let total: Int

    private var progress: Double {
        guard total > 0 else { return 0 }
        return min(1, max(0, Double(done) / Double(total)))
    }

    var body: some View {
        HStack(spacing: 9) {
            ZStack {
                Circle()
                    .stroke(Color.shixuHairline, lineWidth: 4)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(Color.shixuBrand, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(done)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.shixuInk)
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text("已完成")
                    .font(.shixuUI(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.shixuInkSecondary)
                Text("共 \(total) 项")
                    .font(.shixuUI(size: 10.5))
                    .foregroundStyle(Color.shixuInkTertiary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("今天已完成 \(done) 项，共 \(total) 项")
    }
}

private struct TaskSectionView: View {
    let section: TaskSection
    let now: Date
    let onRequestDelete: (TaskItem) -> Void

    @Environment(TaskStore.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var isExpanded: Bool

    init(section: TaskSection, now: Date, onRequestDelete: @escaping (TaskItem) -> Void) {
        self.section = section
        self.now = now
        self.onRequestDelete = onRequestDelete
        _isExpanded = State(initialValue: section.isInitiallyExpanded)
    }

    private var canCollapse: Bool {
        !section.isInitiallyExpanded
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionHeader
            if isExpanded {
                VStack(spacing: 1) {
                    ForEach(section.tasks) { task in
                        TaskRowView(
                            task: task,
                            now: now,
                            isSelected: router.selectedTaskID == task.id && router.isInspectorPresented,
                            onOpen: { router.openTask(task.id) },
                            onRequestDelete: { onRequestDelete(task) }
                        )
                        .id(task.id)
                    }
                }
            }
        }
    }

    private var sectionHeader: some View {
        Group {
            if canCollapse {
                Button {
                    withAnimation(.snappy(duration: 0.22)) {
                        isExpanded.toggle()
                    }
                } label: {
                    headerContent
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .shixuPointingHand()
                .accessibilityLabel("\(section.title)，\(section.tasks.count) 项，\(isExpanded ? "点击收起" : "点击展开")")
            } else {
                headerContent
            }
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 7)
    }

    private var headerContent: some View {
        HStack(spacing: 7) {
            if canCollapse {
                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color.shixuInkTertiary)
                    .frame(width: 10)
            }
            if section.tone == .overdue {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.shixuDanger)
            }
            Text(section.title)
                .font(.shixuUI(size: 12.5, weight: .semibold))
                .foregroundStyle(headerColor)
            Text("\(section.tasks.count)")
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(headerColor.opacity(0.65))
                .padding(.leading, 1)
            Spacer(minLength: 0)
            if canCollapse {
                Text(isExpanded ? "收起" : "展开")
                    .font(.shixuUI(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.shixuInkTertiary)
            }
        }
    }

    private var headerColor: Color {
        switch section.tone {
        case .overdue: .shixuDanger
        case .completed: .shixuInkSecondary
        default: .shixuInk.opacity(0.76)
        }
    }
}
