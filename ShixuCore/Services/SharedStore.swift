import Foundation
import SwiftData

public enum ShixuIdentifiers {
    /// Used by the optional App Group distribution configuration. See README for details.
    public static let appGroupID = "group.com.shixu.todo"
    public static let appBundleID = "com.shixu.todo"
    public static let widgetBundleID = "com.shixu.todo.widget"
    public static let widgetKind = "ShixuTodayWidget"
    public static let sampleSeedKey = "yunzhong.didSeedSamples.v1"
    public static let storeFolderName = "YunzhongData"
    public static let storeFileName = "Yunzhong.store"
    public static let storageModeInfoKey = "ShixuStorageMode"
    public static let sharedFolderPath = "/Users/Shared/YunzhongZaji"
}

public enum ShixuStorageMode: String, Sendable {
    /// The zero-setup local-ad-hoc configuration: a private folder in /Users/Shared,
    /// reachable by the sandboxed app and widget through a narrow temporary exception.
    case sharedFolder
    /// The distribution configuration: a signed App Group shared by both targets.
    case appGroup
}

public enum SharedStore {
    /// SwiftData keeps a fair amount of coordinator machinery alive for each
    /// ModelContainer. Widget timelines can be rebuilt hundreds of times per day,
    /// so the on-disk container is shared by the app, its intents and the widget
    /// extension process instead of building a fresh one per timeline entry.
    @MainActor private static var sharedDiskContainer: ModelContainer?

    public static var schema: Schema {
        Schema([TaskItem.self, TaskList.self])
    }

    public static var storageMode: ShixuStorageMode {
        guard
            let raw = Bundle.main.object(forInfoDictionaryKey: ShixuIdentifiers.storageModeInfoKey) as? String,
            let mode = ShixuStorageMode(rawValue: raw)
        else {
            return .sharedFolder
        }
        return mode
    }

    public static var storageLabel: String {
        storageMode == .appGroup ? "App Group 共享容器" : "本机共享存储"
    }

    /// The app, widget and App Intents all resolve the same on-disk folder. In the
    /// default local-ad-hoc configuration that folder is /Users/Shared/YunzhongZaji;
    /// in the App Group configuration it is the signed group container.
    public static func storeURL(fileManager: FileManager = .default) -> URL {
        let base = storageBaseURL(fileManager: fileManager)
        let folder = base.appendingPathComponent(ShixuIdentifiers.storeFolderName, isDirectory: true)
        try? fileManager.createDirectory(
            at: folder,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        try? fileManager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
        return folder.appendingPathComponent(ShixuIdentifiers.storeFileName)
    }

    private static func storageBaseURL(fileManager: FileManager) -> URL {
        switch storageMode {
        case .appGroup:
            if let group = fileManager.containerURL(forSecurityApplicationGroupIdentifier: ShixuIdentifiers.appGroupID) {
                return group
            }
            return localSharedFolderURL(fileManager: fileManager)
        case .sharedFolder:
            return localSharedFolderURL(fileManager: fileManager)
        }
    }

    private static func localSharedFolderURL(fileManager: FileManager) -> URL {
        let base = URL(fileURLWithPath: ShixuIdentifiers.sharedFolderPath, isDirectory: true)
        try? fileManager.createDirectory(
            at: base,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        try? fileManager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: base.path)
        return base
    }

    @MainActor
    public static func makeContainer(inMemory: Bool = false, fileManager: FileManager = .default) throws -> ModelContainer {
        let schema = Self.schema
        if inMemory {
            let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
            return try ModelContainer(for: schema, configurations: [configuration])
        }
        if let sharedDiskContainer { return sharedDiskContainer }
        let configuration = ModelConfiguration(
            "YunzhongZaji",
            schema: schema,
            url: storeURL(fileManager: fileManager),
            cloudKitDatabase: .none
        )
        let container = try ModelContainer(for: schema, configurations: [configuration])
        sharedDiskContainer = container
        return container
    }

    public static func sharedDefaults() -> UserDefaults {
        if storageMode == .appGroup, let defaults = UserDefaults(suiteName: ShixuIdentifiers.appGroupID) {
            return defaults
        }
        return .standard
    }

    public static func fetchAll(in context: ModelContext) throws -> (tasks: [TaskItem], lists: [TaskList]) {
        let tasks = try context.fetch(FetchDescriptor<TaskItem>())
        let lists = try context.fetch(FetchDescriptor<TaskList>()).sorted { lhs, rhs in
            if lhs.sortOrder != rhs.sortOrder { return lhs.sortOrder < rhs.sortOrder }
            if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
            return lhs.id.uuidString < rhs.id.uuidString
        }
        return (tasks, lists)
    }

    public static func storePathDescription(fileManager: FileManager = .default) -> String {
        let url = storeURL(fileManager: fileManager)
        return url.deletingLastPathComponent().path
    }
}
