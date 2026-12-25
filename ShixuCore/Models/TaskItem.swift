import Foundation
import SwiftData

@Model
public final class TaskItem {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var notes: String
    public var createdAt: Date
    public var dueDate: Date?
    public var dueHasTime: Bool
    public var reminderDate: Date?
    public var priorityRaw: Int
    public var isCompleted: Bool
    public var completedAt: Date?

    public var list: TaskList?
    public var parent: TaskItem?

    @Relationship(deleteRule: .cascade, inverse: \TaskItem.parent)
    public var subtasks: [TaskItem] = []

    public init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        createdAt: Date = .now,
        dueDate: Date? = nil,
        dueHasTime: Bool = false,
        reminderDate: Date? = nil,
        priority: TaskPriority = .none,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        list: TaskList? = nil,
        parent: TaskItem? = nil
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.createdAt = createdAt
        self.dueDate = dueDate
        self.dueHasTime = dueHasTime
        self.reminderDate = reminderDate
        self.priorityRaw = priority.rawValue
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.list = list
        self.parent = parent
    }

    public var priority: TaskPriority {
        get { TaskPriority(rawValue: priorityRaw) ?? .none }
        set { priorityRaw = newValue.rawValue }
    }

    public var sortedSubtasks: [TaskItem] {
        subtasks.sorted { lhs, rhs in
            if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }

    public var completedSubtaskCount: Int {
        subtaskCounts.completed
    }

    public var subtaskCounts: (total: Int, completed: Int) {
        var total = 0
        var completed = 0
        var stack = subtasks
        while let item = stack.popLast() {
            total += 1
            if item.isCompleted { completed += 1 }
            stack.append(contentsOf: item.subtasks)
        }
        return (total, completed)
    }

    public var hasSubtasks: Bool {
        subtaskCounts.total > 0
    }
}
