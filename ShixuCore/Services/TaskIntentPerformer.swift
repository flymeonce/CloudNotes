import Foundation
import SwiftData
import WidgetKit

public enum TaskIntentError: LocalizedError {
    case invalidTaskIdentifier
    case taskNotFound
    case emptyTitle

    public var errorDescription: String? {
        switch self {
        case .invalidTaskIdentifier: "任务标识无效。"
        case .taskNotFound: "找不到这项任务，它可能已经被删除。"
        case .emptyTitle: "请先写下任务标题。"
        }
    }
}

public struct TaskCreationReceipt: Sendable, Equatable {
    public let id: UUID
    public let title: String
    public let listName: String

    public init(id: UUID, title: String, listName: String) {
        self.id = id
        self.title = title
        self.listName = listName
    }
}

/// App Intent operations. Each call opens a fresh ModelContext against the shared store, then
/// pokes both notification centres so a running app and every widget reload.
public enum TaskIntentPerformer {
    @MainActor
    @discardableResult
    public static func toggleCompletion(taskID: String, now: Date = .now) throws -> Bool {
        guard let id = UUID(uuidString: taskID) else { throw TaskIntentError.invalidTaskIdentifier }
        let container = try SharedStore.makeContainer()
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let tasks = try context.fetch(FetchDescriptor<TaskItem>())
        guard let task = tasks.first(where: { $0.id == id }) else { throw TaskIntentError.taskNotFound }

        TaskMutations.toggleCompletion(task, now: now)
        if task.isCompleted {
            var ids = [task.id]
            var stack = task.subtasks
            while let child = stack.popLast() {
                ids.append(child.id)
                stack.append(contentsOf: child.subtasks)
            }
            NotificationScheduler.cancelPending(taskIDs: ids)
        }
        try context.save()
        announceStoreChange()
        return task.isCompleted
    }

    /// Deletes a task (and its subtasks via the model's cascade rule) from a widget.
    /// This is intentionally idempotent so a stale second tap on a just-deleted row
    /// is a harmless no-op instead of surfacing an error in WidgetKit.
    @MainActor
    @discardableResult
    public static func deleteTask(taskID: String) throws -> Bool {
        guard let id = UUID(uuidString: taskID) else { throw TaskIntentError.invalidTaskIdentifier }
        let container = try SharedStore.makeContainer()
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let tasks = try context.fetch(FetchDescriptor<TaskItem>())
        guard let task = tasks.first(where: { $0.id == id }) else { return false }

        var ids = [task.id]
        var stack = task.subtasks
        while let child = stack.popLast() {
            ids.append(child.id)
            stack.append(contentsOf: child.subtasks)
        }
        context.delete(task)
        try context.save()
        NotificationScheduler.cancelPending(taskIDs: ids)
        announceStoreChange()
        return true
    }

    @MainActor
    public static func addTask(
        title: String,
        listName: String? = nil,
        now: Date = .now
    ) throws -> TaskCreationReceipt {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { throw TaskIntentError.emptyTitle }

        let container = try SharedStore.makeContainer()
        let context = ModelContext(container)
        context.autosaveEnabled = false
        var lists = try context.fetch(FetchDescriptor<TaskList>())

        if lists.isEmpty {
            let inbox = TaskList(name: "收集箱", color: .ink, isInbox: true, sortOrder: 0, createdAt: now)
            context.insert(inbox)
            lists = [inbox]
        }

        let requested = listName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let target = lists.first(where: { $0.name.localizedCaseInsensitiveCompare(requested) == .orderedSame })
            ?? lists.first(where: \.isInbox)
            ?? lists[0]
        let item = TaskItem(title: cleanTitle, createdAt: now, list: target)
        context.insert(item)
        try context.save()
        announceStoreChange()
        return TaskCreationReceipt(id: item.id, title: item.title, listName: target.name)
    }

    private static func announceStoreChange() {
        WidgetCenter.shared.reloadAllTimelines()
        DistributedNotificationCenter.default().postNotificationName(
            .shixuStoreChanged,
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
        NotificationCenter.default.post(name: .shixuLocalStoreChanged, object: nil)
    }
}
