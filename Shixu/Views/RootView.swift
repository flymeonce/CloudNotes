import AppKit
import Combine
import ShixuCore
import SwiftUI
import WidgetKit

struct RootView: View {
    @Environment(TaskStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(ReminderCenter.self) private var reminders
    @State private var pendingExternalRefresh: Task<Void, Never>?

    var body: some View {
        @Bindable var router = router

        ZStack {
            Color.shixuPaper
                .ignoresSafeArea()

            HStack(spacing: 0) {
                if !router.isSidebarCollapsed {
                    SidebarView()
                        .frame(width: ShixuMetrics.sidebarWidth)
                        .transition(.move(edge: .leading).combined(with: .opacity))
                    Rectangle()
                        .fill(Color.shixuSidebarLine)
                        .frame(width: 1)
                        .transition(.opacity)
                }

                VStack(spacing: 0) {
                    DetailTopBar(onNewTask: { presentComposer() })
                    TaskListPage(scope: router.selection)
                        .id(router.selection)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                if router.isInspectorPresented,
                   let id = router.selectedTaskID,
                   store.task(id: id) != nil {
                    Rectangle()
                        .fill(Color.shixuHairline)
                        .frame(width: 1)
                        .transition(.opacity)
                    TaskInspectorView(taskID: id)
                        .frame(width: ShixuMetrics.inspectorWidth)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .animation(.snappy(duration: 0.26), value: router.isSidebarCollapsed)
            .animation(.snappy(duration: 0.26), value: router.isInspectorPresented)
        }
        .frame(minWidth: 1040, minHeight: 680)
        .ignoresSafeArea(.container, edges: .top)
        .background(Color.shixuPaper)
        .tint(Color.shixuBrand)
        .sheet(item: $router.composerSeed) { seed in
            AddTaskSheet(seed: seed)
        }
        .alert(
            "删除这项任务？",
            isPresented: Binding(
                get: { router.pendingDeletion != nil },
                set: { if !$0 { router.pendingDeletion = nil } }
            ),
            presenting: router.pendingDeletion
        ) { deletion in
            Button("删除", role: .destructive) {
                confirmDeletion(deletion)
            }
            Button("取消", role: .cancel) {
                router.pendingDeletion = nil
            }
        } message: { deletion in
            Text(
                deletion.includesSubtasks
                    ? "「\(deletion.title)」和它的子任务会一并删除，且无法撤销。"
                    : "「\(deletion.title)」会被永久删除，且无法撤销。"
            )
        }
        .onOpenURL { url in
            if let route = ShixuDeepLink.parse(url) {
                handleRoute(route)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .shixuOpenRoute)) { note in
            _ = DeepLinkInbox.shared.take()
            if let route = note.object as? ShixuRoute {
                handleRoute(route)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .shixuNewTaskRequested)) { _ in
            presentComposer()
        }
        .onReceive(NotificationCenter.default.publisher(for: .shixuToggleInspectorRequested)) { _ in
            toggleInspector()
        }
        .onReceive(NotificationCenter.default.publisher(for: .shixuLocalStoreChanged)) { _ in
            scheduleExternalRefresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            scheduleExternalRefresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            store.flush()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            store.flush()
        }
        .onChange(of: router.isInspectorPresented) { _, isPresented in
            if !isPresented { store.flush() }
        }
        .task {
            await reminders.refresh()
            if let route = DeepLinkInbox.shared.take() {
                handleRoute(route)
            }
        }
        .task(id: store.revision) {
            // Coalesce bursts of revisions so a quick sequence of edits or
            // store-change notifications only syncs reminders and reloads
            // WidgetKit once. Cancellation exits before any follow-up work.
            do {
                try await Task.sleep(nanoseconds: 250_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            await reminders.sync(tasks: store.tasks, now: .now)
            guard !Task.isCancelled else { return }
            WidgetCenter.shared.reloadAllTimelines()
        }
        .task {
            for await _ in DistributedNotificationCenter.default().notifications(named: .shixuStoreChanged) {
                await MainActor.run {
                    scheduleExternalRefresh()
                }
            }
        }
    }

    // MARK: Routes

    private func presentComposer(initialTitle: String? = nil) {
        let now = Date.now
        let calendar = Calendar.current
        let listID: UUID?
        let dueDate: Date?
        switch router.selection {
        case .smart(.today):
            listID = store.inbox?.id
            dueDate = calendar.startOfDay(for: now)
        case .smart(.upcoming), .smart(.all), .smart(.completed):
            listID = store.inbox?.id
            dueDate = nil
        case .list(let id):
            listID = store.list(id: id)?.id ?? store.inbox?.id
            dueDate = nil
        }
        router.composerSeed = ComposerSeed(
            listID: listID,
            dueDate: dueDate,
            dueHasTime: false,
            initialTitle: initialTitle ?? ""
        )
    }

    private func handleRoute(_ route: ShixuRoute) {
        switch route {
        case .today:
            router.selection = .smart(.today)
            router.searchText = ""
        case .upcoming:
            router.selection = .smart(.upcoming)
            router.searchText = ""
        case .all:
            router.selection = .smart(.all)
            router.searchText = ""
        case .completed:
            router.selection = .smart(.completed)
            router.searchText = ""
        case .list(let id):
            guard store.list(id: id) != nil else { return }
            router.selection = .list(id)
            router.searchText = ""
        case .task(let id):
            openTaskRoute(id)
        case .newTask(let title):
            presentComposer(initialTitle: title)
        }
    }

    private func openTaskRoute(_ id: UUID) {
        guard let task = store.task(id: id) else { return }
        var root = task
        while let parent = root.parent { root = parent }
        let now = Date.now
        let calendar = Calendar.current
        let scope: SidebarScope
        if let due = root.dueDate,
           calendar.isDate(due, inSameDayAs: now) || TaskDateText.isOverdue(root, now: now, calendar: calendar) {
            scope = .smart(.today)
        } else if let due = root.dueDate, calendar.startOfDay(for: due) > calendar.startOfDay(for: now) {
            scope = .smart(.upcoming)
        } else if let listID = root.list?.id, store.list(id: listID) != nil {
            scope = .list(listID)
        } else {
            scope = .smart(.all)
        }
        router.selection = scope
        router.searchText = ""
        router.openTask(id)
    }

    private func toggleInspector() {
        if router.isInspectorPresented {
            router.closeInspector()
            return
        }
        if let id = router.selectedTaskID, store.task(id: id) != nil {
            router.openTask(id)
            return
        }
        let visible = TaskQueries.sections(
            scope: router.selection,
            allTasks: store.tasks,
            lists: store.lists,
            now: .now,
            search: router.searchText
        )
        if let first = visible.first?.tasks.first {
            router.openTask(first.id)
        }
    }

    // MARK: Coordination

    /// Local activation, widget writes and the local-change notification often
    /// arrive together. Debounce them into one disk reload instead of churning
    /// fresh ModelContexts (and SwiftUI observation state) for each duplicate.
    private func scheduleExternalRefresh() {
        pendingExternalRefresh?.cancel()
        pendingExternalRefresh = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: 300_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            pendingExternalRefresh = nil
            refreshFromExternalChange()
        }
    }

    private func confirmDeletion(_ deletion: PendingDeletion) {
        guard let task = store.task(id: deletion.taskID) else {
            router.pendingDeletion = nil
            return
        }
        withAnimation(.snappy(duration: 0.24)) {
            store.delete(task)
            router.pendingDeletion = nil
            if router.selectedTaskID == task.id || (router.selectedTaskID.flatMap { store.task(id: $0) } == nil) {
                router.closeInspector()
            }
        }
    }

    private func refreshFromExternalChange() {
        store.flush()
        store.reloadFromDisk()
        reconcileAfterReload()
    }

    private func reconcileAfterReload() {
        if let id = router.selectedTaskID, store.task(id: id) == nil {
            router.closeInspector()
        }
        if case .list(let id) = router.selection, store.list(id: id) == nil {
            router.selection = .smart(.today)
        }
    }
}

private struct DetailTopBar: View {
    let onNewTask: () -> Void

    @Environment(TaskStore.self) private var store
    @Environment(AppRouter.self) private var router
    @FocusState private var isSearchFocused: Bool
    @State private var isSearchHovering = false

    var body: some View {
        @Bindable var router = router

        HStack(spacing: 9) {
            Button {
                withAnimation(.snappy(duration: 0.26)) {
                    router.isSidebarCollapsed.toggle()
                }
            } label: {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 14, weight: .medium))
            }
            .buttonStyle(ShixuIconButtonStyle(size: 32))
            .help(router.isSidebarCollapsed ? "显示侧边栏" : "隐藏侧边栏")
            .accessibilityLabel(router.isSidebarCollapsed ? "显示侧边栏" : "隐藏侧边栏")

            Spacer(minLength: 10)

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(isSearchFocused ? Color.shixuBrand : Color.shixuInkTertiary)
                TextField("搜索任务", text: $router.searchText)
                    .textFieldStyle(.plain)
                    .font(.shixuUI(size: 12.5))
                    .foregroundStyle(Color.shixuInk)
                    .focused($isSearchFocused)
                    .onSubmit {
                        isSearchFocused = false
                    }
                    .accessibilityLabel("搜索任务")
                if !router.searchText.isEmpty {
                    Button {
                        router.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Color.shixuInkTertiary)
                    }
                    .buttonStyle(.plain)
                    .shixuPointingHand()
                    .help("清空搜索")
                    .accessibilityLabel("清空搜索")
                } else if isSearchFocused {
                    Text("⌘F")
                        .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color.shixuInkTertiary)
                        .padding(.horizontal, 5)
                        .frame(height: 18)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(Color.shixuSurface)
                        )
                }
            }
            .padding(.horizontal, 10)
            .frame(width: 202, height: 32)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.shixuPaperRaised)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(
                                isSearchFocused ? Color.shixuBrand : Color.shixuHairline,
                                lineWidth: isSearchFocused ? 1.5 : 1
                            )
                    )
            )
            .onHover { isSearchHovering = $0 }
            .animation(.easeOut(duration: 0.14), value: isSearchFocused)
            .onReceive(NotificationCenter.default.publisher(for: .shixuFocusSearchRequested)) { _ in
                isSearchFocused = true
            }

            Button {
                onNewTask()
            } label: {
                Label("新建任务", systemImage: "plus")
            }
            .buttonStyle(ShixuPrimaryButtonStyle())
            .help("新建任务（⌘N）")
            .accessibilityLabel("新建任务")
        }
        .padding(.leading, router.isSidebarCollapsed ? 82 : 22)
        .padding(.trailing, 24)
        .padding(.top, 18)
        .padding(.bottom, 3)
        .background(WindowDragArea())
        .background(Color.shixuPaper)
    }
}
