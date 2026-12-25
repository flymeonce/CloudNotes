import Foundation

/// A value-type copy of a task, safe to pass to WidgetKit and for pure tests.
public struct TaskSnapshot: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public let title: String
    public let notes: String
    public let dueDate: Date?
    public let dueHasTime: Bool
    public let reminderDate: Date?
    public let priorityRaw: Int
    public let isCompleted: Bool
    public let completedAt: Date?
    public let createdAt: Date
    public let listID: UUID?
    public let listName: String
    public let listColorRaw: String
    public let parentID: UUID?
    public let subtaskTotal: Int
    public let subtaskCompleted: Int

    public init(
        id: UUID = UUID(),
        title: String,
        notes: String = "",
        dueDate: Date? = nil,
        dueHasTime: Bool = false,
        reminderDate: Date? = nil,
        priorityRaw: Int = 0,
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        createdAt: Date = .now,
        listID: UUID? = nil,
        listName: String = "收集箱",
        listColorRaw: String = ListColor.ink.rawValue,
        parentID: UUID? = nil,
        subtaskTotal: Int = 0,
        subtaskCompleted: Int = 0
    ) {
        self.id = id
        self.title = title
        self.notes = notes
        self.dueDate = dueDate
        self.dueHasTime = dueHasTime
        self.reminderDate = reminderDate
        self.priorityRaw = priorityRaw
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.createdAt = createdAt
        self.listID = listID
        self.listName = listName
        self.listColorRaw = listColorRaw
        self.parentID = parentID
        self.subtaskTotal = subtaskTotal
        self.subtaskCompleted = subtaskCompleted
    }

    public init(task: TaskItem) {
        let counts = task.subtaskCounts
        self.init(
            id: task.id,
            title: task.title,
            notes: task.notes,
            dueDate: task.dueDate,
            dueHasTime: task.dueHasTime,
            reminderDate: task.reminderDate,
            priorityRaw: task.priorityRaw,
            isCompleted: task.isCompleted,
            completedAt: task.completedAt,
            createdAt: task.createdAt,
            listID: task.list?.id,
            listName: task.list?.name ?? "未分类",
            listColorRaw: task.list?.colorRaw ?? ListColor.ink.rawValue,
            parentID: task.parent?.id,
            subtaskTotal: counts.total,
            subtaskCompleted: counts.completed
        )
    }

    public var listColor: ListColor {
        ListColor(rawValue: listColorRaw) ?? .ink
    }

    public var priority: TaskPriority {
        TaskPriority(rawValue: priorityRaw) ?? .none
    }
}
