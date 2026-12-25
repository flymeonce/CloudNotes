import Foundation

public enum ShixuRoute: Equatable, Sendable {
    case today
    case upcoming
    case all
    case completed
    case list(UUID)
    case task(UUID)
    case newTask(String?)
}

public enum ShixuDeepLink {
    public static let scheme = "yunzhong"

    public static func url(for route: ShixuRoute) -> URL {
        switch route {
        case .today: return URL(string: "\(scheme)://today")!
        case .upcoming: return URL(string: "\(scheme)://upcoming")!
        case .all: return URL(string: "\(scheme)://all")!
        case .completed: return URL(string: "\(scheme)://completed")!
        case .list(let id): return URL(string: "\(scheme)://list/\(id.uuidString)")!
        case .task(let id): return URL(string: "\(scheme)://task/\(id.uuidString)")!
        case .newTask(let title):
            var components = URLComponents()
            components.scheme = scheme
            components.host = "new"
            if let title, !title.isEmpty {
                components.queryItems = [URLQueryItem(name: "title", value: title)]
            }
            return components.url ?? URL(string: "\(scheme)://new")!
        }
    }

    public static func parse(_ url: URL) -> ShixuRoute? {
        guard url.scheme?.lowercased() == scheme, let host = url.host?.lowercased() else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        switch host {
        case "today":
            return .today
        case "upcoming":
            return .upcoming
        case "all":
            return .all
        case "completed":
            return .completed
        case "list":
            guard let value = parts.first, let id = UUID(uuidString: value) else { return nil }
            return .list(id)
        case "task":
            guard let value = parts.first, let id = UUID(uuidString: value) else { return nil }
            return .task(id)
        case "new":
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            let title = components?.queryItems?.first(where: { $0.name == "title" })?.value
            return .newTask(title)
        default:
            return nil
        }
    }
}

public extension Notification.Name {
    /// Posted through DistributedNotificationCenter so the app and widget extension can hear writes.
    static let shixuStoreChanged = Notification.Name("com.shixu.todo.storeChanged")
    /// Posted with NotificationCenter when the change happened in the same process.
    static let shixuLocalStoreChanged = Notification.Name("com.shixu.todo.localStoreChanged")
    static let shixuOpenTask = Notification.Name("com.shixu.todo.openTask")
    static let shixuOpenRoute = Notification.Name("com.shixu.todo.openRoute")
    static let shixuNewTaskRequested = Notification.Name("com.shixu.todo.newTaskRequested")
    static let shixuFocusSearchRequested = Notification.Name("com.shixu.todo.focusSearchRequested")
    static let shixuToggleInspectorRequested = Notification.Name("com.shixu.todo.toggleInspectorRequested")
}
