import Foundation
import UserNotifications

public struct ReminderDescriptor: Identifiable, Equatable, Sendable {
    public let taskID: UUID
    public let title: String
    public let fireDate: Date
    public let dueDate: Date?
    public let dueHasTime: Bool

    public var id: String { NotificationScheduler.identifier(for: taskID) }

    public init(taskID: UUID, title: String, fireDate: Date, dueDate: Date?, dueHasTime: Bool) {
        self.taskID = taskID
        self.title = title
        self.fireDate = fireDate
        self.dueDate = dueDate
        self.dueHasTime = dueHasTime
    }
}

public enum NotificationScheduler {
    public static let identifierPrefix = "shixu.reminder."

    public static func identifier(for taskID: UUID) -> String {
        identifierPrefix + taskID.uuidString.lowercased()
    }

    public static func descriptors(from tasks: [TaskItem], now: Date = .now) -> [ReminderDescriptor] {
        tasks.compactMap { task in
            guard !task.isCompleted, let reminder = task.reminderDate, reminder > now else { return nil }
            return ReminderDescriptor(
                taskID: task.id,
                title: task.title,
                fireDate: reminder,
                dueDate: task.dueDate,
                dueHasTime: task.dueHasTime
            )
        }
        .sorted { $0.fireDate < $1.fireDate }
    }

    public static func descriptors(from snapshots: [TaskSnapshot], now: Date = .now) -> [ReminderDescriptor] {
        snapshots.compactMap { task in
            guard !task.isCompleted, let reminder = task.reminderDate, reminder > now else { return nil }
            return ReminderDescriptor(
                taskID: task.id,
                title: task.title,
                fireDate: reminder,
                dueDate: task.dueDate,
                dueHasTime: task.dueHasTime
            )
        }
        .sorted { $0.fireDate < $1.fireDate }
    }

    public static func buildRequest(
        for descriptor: ReminderDescriptor,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> UNNotificationRequest? {
        guard descriptor.fireDate > now else { return nil }
        let content = UNMutableNotificationContent()
        content.title = descriptor.title
        if let due = descriptor.dueDate {
            let dueText = TaskDateText.notificationDueText(
                dueDate: due,
                hasTime: descriptor.dueHasTime,
                relativeTo: descriptor.fireDate,
                calendar: calendar
            )
            content.body = "\(dueText) · 点按查看任务"
        } else {
            content.body = "到时间处理这件事了 · 点按查看任务"
        }
        content.sound = .default
        content.threadIdentifier = "shixu.tasks"
        content.userInfo = ["taskID": descriptor.taskID.uuidString]

        var components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: descriptor.fireDate)
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(
            identifier: identifier(for: descriptor.taskID),
            content: content,
            trigger: trigger
        )
    }

    /// Replaces only this app's pending reminders; unrelated notifications are left untouched.
    @discardableResult
    public static func replacePending(
        with descriptors: [ReminderDescriptor],
        now: Date = .now,
        calendar: Calendar = .current
    ) async -> Int {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard isUsable(settings.authorizationStatus) else { return 0 }

        let pending = await center.pendingNotificationRequests()
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)

        var scheduled = 0
        for descriptor in descriptors {
            guard let request = buildRequest(for: descriptor, now: now, calendar: calendar) else { continue }
            do {
                try await center.add(request)
                scheduled += 1
            } catch {
                // One bad request should not stop the rest from being scheduled.
                continue
            }
        }
        return scheduled
    }

    public static func cancelPending(taskIDs: [UUID]) {
        let identifiers = taskIDs.map(identifier(for:))
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    public static func cancelPending(taskID: UUID) {
        cancelPending(taskIDs: [taskID])
    }

    public static func pendingCount() async -> Int {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        return pending.filter { $0.identifier.hasPrefix(identifierPrefix) }.count
    }

    public static func isUsable(_ status: UNAuthorizationStatus) -> Bool {
        status == .authorized || status == .provisional
    }
}
