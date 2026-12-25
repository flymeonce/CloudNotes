import Foundation

public enum TaskMutations {
    /// Completes a task and cascades through its subtasks. Reopening a parent reopens only
    /// children that were completed in the same cascade, so separately completed work is kept.
    public static func toggleCompletion(
        _ task: TaskItem,
        now: Date = .now
    ) {
        setCompletion(task, to: !task.isCompleted, now: now)
    }

    public static func setCompletion(_ task: TaskItem, to completed: Bool, now: Date = .now) {
        if completed {
            guard !task.isCompleted else { return }
            let stamp = now
            task.isCompleted = true
            task.completedAt = stamp
            for child in task.subtasks where !child.isCompleted {
                setCompletion(child, to: true, now: stamp)
            }
        } else {
            guard task.isCompleted else { return }
            let oldStamp = task.completedAt
            task.isCompleted = false
            task.completedAt = nil

            if let oldStamp {
                for child in task.subtasks where child.isCompleted && child.completedAt == oldStamp {
                    setCompletion(child, to: false, now: now)
                }
            }
            reopenAncestors(startingAt: task.parent)
        }
    }

    /// Any ancestor that was completed is reopened when one of its subtasks becomes active work again.
    public static func reopenAncestors(startingAt task: TaskItem?) {
        var current = task
        while let item = current, item.isCompleted {
            item.isCompleted = false
            item.completedAt = nil
            current = item.parent
        }
    }

    public static func reopenForNewSubtask(_ task: TaskItem) {
        if task.isCompleted {
            task.isCompleted = false
            task.completedAt = nil
        }
        reopenAncestors(startingAt: task.parent)
    }

    public static func normalizedDueDate(_ date: Date, hasTime: Bool, calendar: Calendar = .current) -> Date {
        hasTime ? date : calendar.startOfDay(for: date)
    }

    public static func normalizedReminderDate(_ date: Date, calendar: Calendar = .current) -> Date {
        var parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        parts.second = 0
        return calendar.date(from: parts) ?? date
    }
}
