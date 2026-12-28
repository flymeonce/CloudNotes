import Foundation

public enum TodayDigestMode: String, Sendable {
    case today
    case upcoming
    case empty
}

/// The small, value-only view of the day that both the widget and its tests consume.
public struct TodayDigest: Sendable, Equatable {
    public let generatedAt: Date
    public let mode: TodayDigestMode
    public let activeTasks: [TaskSnapshot]
    public let completedToday: [TaskSnapshot]
    public let upcomingTasks: [TaskSnapshot]
    public let unscheduledTasks: [TaskSnapshot]
    public let totalCount: Int
    public let completedCount: Int

    public var remainingCount: Int {
        switch mode {
        case .today: activeTasks.count
        case .upcoming: upcomingTasks.count
        case .empty: 0
        }
    }

    public var progress: Double {
        guard totalCount > 0 else { return 0 }
        return min(1, max(0, Double(completedCount) / Double(totalCount)))
    }

    public var displayTasks: [TaskSnapshot] {
        switch mode {
        case .today: activeTasks + completedToday
        case .upcoming: upcomingTasks
        case .empty: []
        }
    }

    public var primaryRoute: ShixuRoute {
        if let first = activeTasks.first {
            return .task(first.id)
        }
        if let first = displayTasks.first {
            return .task(first.id)
        }
        return .today
    }
}

public enum TodayDigestBuilder {
    public static func build(
        tasks: [TaskSnapshot],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> TodayDigest {
        let top = tasks.filter { $0.parentID == nil }

        let active = top
            .filter { task in
                guard !task.isCompleted, let due = task.dueDate else { return false }
                return calendar.isDate(due, inSameDayAs: now)
                    || TaskDateText.isOverdue(task, now: now, calendar: calendar)
            }
            .sorted { lhs, rhs in
                let leftOverdue = TaskDateText.isOverdue(lhs, now: now, calendar: calendar)
                let rightOverdue = TaskDateText.isOverdue(rhs, now: now, calendar: calendar)
                if leftOverdue != rightOverdue { return leftOverdue }
                let leftDue = lhs.dueDate ?? .distantFuture
                let rightDue = rhs.dueDate ?? .distantFuture
                if leftDue != rightDue { return leftDue < rightDue }
                if lhs.priorityRaw != rhs.priorityRaw { return lhs.priorityRaw > rhs.priorityRaw }
                if lhs.createdAt != rhs.createdAt { return lhs.createdAt > rhs.createdAt }
                return lhs.id.uuidString < rhs.id.uuidString
            }

        let completedToday = top
            .filter { task in
                guard task.isCompleted, let completedAt = task.completedAt else { return false }
                return calendar.isDate(completedAt, inSameDayAs: now)
            }
            .sorted { lhs, rhs in
                let left = lhs.completedAt ?? lhs.createdAt
                let right = rhs.completedAt ?? rhs.createdAt
                if left != right { return left > right }
                return lhs.id.uuidString < rhs.id.uuidString
            }

        let upcoming = top
            .filter { task in
                guard !task.isCompleted, let due = task.dueDate else { return false }
                return calendar.startOfDay(for: due) > calendar.startOfDay(for: now)
            }
            .sorted { lhs, rhs in
                let leftDue = lhs.dueDate ?? .distantFuture
                let rightDue = rhs.dueDate ?? .distantFuture
                if leftDue != rightDue { return leftDue < rightDue }
                if lhs.priorityRaw != rhs.priorityRaw { return lhs.priorityRaw > rhs.priorityRaw }
                return lhs.id.uuidString < rhs.id.uuidString
            }

        let unscheduled = top
            .filter { !$0.isCompleted && $0.dueDate == nil }
            .sorted { lhs, rhs in
                if lhs.priorityRaw != rhs.priorityRaw { return lhs.priorityRaw > rhs.priorityRaw }
                if lhs.createdAt != rhs.createdAt { return lhs.createdAt > rhs.createdAt }
                return lhs.id.uuidString < rhs.id.uuidString
            }

        let mode: TodayDigestMode
        let totalCount: Int
        let completedCount: Int

        if active.isEmpty && completedToday.isEmpty {
            if upcoming.isEmpty {
                mode = .empty
                totalCount = 0
                completedCount = 0
            } else {
                mode = .upcoming
                totalCount = upcoming.count
                completedCount = 0
            }
        } else {
            mode = .today
            totalCount = active.count + completedToday.count
            completedCount = completedToday.count
        }

        return TodayDigest(
            generatedAt: now,
            mode: mode,
            activeTasks: active,
            completedToday: completedToday,
            upcomingTasks: upcoming,
            unscheduledTasks: unscheduled,
            totalCount: totalCount,
            completedCount: completedCount
        )
    }

    public static func nextRefreshDate(
        for digest: TodayDigest,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> Date {
        let fifteenMinutes = now.addingTimeInterval(15 * 60)
        let tomorrow = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(86_400))
        var candidates = [fifteenMinutes, tomorrow]
        for task in digest.displayTasks where !task.isCompleted {
            if let due = task.dueDate, due > now, due < tomorrow {
                candidates.append(due)
            }
        }
        return candidates.min() ?? fifteenMinutes
    }
}

public enum WidgetPreviewData {
    /// Realistic placeholder used by the widget gallery, before any local data exists.
    public static func digest(now: Date = .now, calendar: Calendar = .current) -> TodayDigest {
        let today = calendar.startOfDay(for: now)
        let listID = UUID()
        let samples = [
            TaskSnapshot(
                title: "给阳台的植物换盆",
                dueDate: calendar.date(bySettingHour: 19, minute: 0, second: 0, of: today),
                dueHasTime: true,
                listID: listID,
                listName: "生活",
                listColorRaw: ListColor.stone.rawValue
            ),
            TaskSnapshot(
                title: "整理本周进展，写下下周的三件要事",
                dueDate: calendar.date(bySettingHour: 17, minute: 30, second: 0, of: today),
                dueHasTime: true,
                priorityRaw: TaskPriority.high.rawValue,
                listID: listID,
                listName: "工作",
                listColorRaw: ListColor.slate.rawValue,
                subtaskTotal: 3,
                subtaskCompleted: 1
            ),
            TaskSnapshot(
                title: "给妈妈打个电话",
                dueDate: today,
                dueHasTime: false,
                listID: listID,
                listName: "生活",
                listColorRaw: ListColor.stone.rawValue
            ),
            TaskSnapshot(
                title: "晨间散步 20 分钟",
                dueDate: today,
                dueHasTime: false,
                isCompleted: true,
                completedAt: now.addingTimeInterval(-1800),
                listID: listID,
                listName: "生活",
                listColorRaw: ListColor.stone.rawValue
            ),
            TaskSnapshot(
                title: "想想下个月的工作重点",
                priorityRaw: TaskPriority.high.rawValue,
                createdAt: now.addingTimeInterval(-3600),
                listID: listID,
                listName: "工作",
                listColorRaw: ListColor.slate.rawValue
            ),
            TaskSnapshot(
                title: "读完《置身事内》第三章",
                createdAt: now.addingTimeInterval(-7200),
                listID: listID,
                listName: "学习",
                listColorRaw: ListColor.mist.rawValue,
                subtaskTotal: 4,
                subtaskCompleted: 2
            ),
            TaskSnapshot(
                title: "整理书架，挑出要送人的旧书",
                createdAt: now.addingTimeInterval(-10_800),
                listID: listID,
                listName: "生活",
                listColorRaw: ListColor.stone.rawValue
            ),
            TaskSnapshot(
                title: "给书桌换一盏更亮的灯",
                createdAt: now.addingTimeInterval(-14_400),
                listID: listID,
                listName: "生活",
                listColorRaw: ListColor.stone.rawValue
            )
        ]
        return TodayDigestBuilder.build(tasks: samples, now: now, calendar: calendar)
    }
}
