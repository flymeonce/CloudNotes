import Foundation
import Observation
import ShixuCore

struct ComposerSeed: Identifiable {
    let id = UUID()
    var listID: UUID?
    var dueDate: Date?
    var dueHasTime: Bool = false
    var initialTitle: String = ""
}

struct PendingDeletion: Identifiable {
    let id = UUID()
    let taskID: UUID
    let title: String
    let includesSubtasks: Bool
}

@MainActor
@Observable
final class AppRouter {
    var selection: SidebarScope = .smart(.today)
    var selectedTaskID: UUID?
    var isInspectorPresented = false
    var isSidebarCollapsed = false
    var searchText = ""
    var composerSeed: ComposerSeed?
    var pendingDeletion: PendingDeletion?

    func openTask(_ id: UUID) {
        selectedTaskID = id
        isInspectorPresented = true
    }

    func closeInspector() {
        isInspectorPresented = false
        selectedTaskID = nil
    }

    func requestDeletion(of task: TaskItem) {
        pendingDeletion = PendingDeletion(
            taskID: task.id,
            title: task.title,
            includesSubtasks: task.hasSubtasks
        )
    }
}

/// Hands notification clicks and widget deep links to the view hierarchy even when
/// the app was just launched and RootView has not subscribed yet.
@MainActor
final class DeepLinkInbox {
    static let shared = DeepLinkInbox()
    private var pending: ShixuRoute?

    func deliver(_ route: ShixuRoute) {
        pending = route
        NotificationCenter.default.post(name: .shixuOpenRoute, object: route)
    }

    func take() -> ShixuRoute? {
        defer { pending = nil }
        return pending
    }
}
