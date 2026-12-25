import Foundation
import SwiftData

@Model
public final class TaskList {
    @Attribute(.unique) public var id: UUID
    public var name: String
    public var colorRaw: String
    public var isInbox: Bool
    public var sortOrder: Int
    public var createdAt: Date

    @Relationship(deleteRule: .nullify, inverse: \TaskItem.list)
    public var tasks: [TaskItem] = []

    public init(
        id: UUID = UUID(),
        name: String,
        color: ListColor = .ink,
        isInbox: Bool = false,
        sortOrder: Int = 0,
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.colorRaw = color.rawValue
        self.isInbox = isInbox
        self.sortOrder = sortOrder
        self.createdAt = createdAt
    }

    public var color: ListColor {
        get { ListColor(rawValue: colorRaw) ?? .ink }
        set { colorRaw = newValue.rawValue }
    }
}
