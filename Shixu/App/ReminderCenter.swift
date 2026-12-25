import AppKit
import Foundation
import Observation
import ShixuCore
import UserNotifications

@MainActor
@Observable
final class ReminderCenter {
    var authorizationStatus: UNAuthorizationStatus = .notDetermined
    var pendingCount: Int = 0
    var lastErrorMessage: String?
    var isRequesting = false

    private let center = UNUserNotificationCenter.current()

    var isUsable: Bool {
        NotificationScheduler.isUsable(authorizationStatus)
    }

    var isDenied: Bool {
        authorizationStatus == .denied
    }

    var isDetermined: Bool {
        authorizationStatus != .notDetermined
    }

    var statusTitle: String {
        switch authorizationStatus {
        case .authorized, .provisional: "到期提醒已开启"
        case .denied: "系统通知已关闭"
        case .notDetermined: "开启到期提醒"
        @unknown default: "开启到期提醒"
        }
    }

    var statusDetail: String {
        switch authorizationStatus {
        case .authorized, .provisional:
            pendingCount > 0 ? "已排期 \(pendingCount) 个提醒" : "有提醒时间时，会准时通知你"
        case .denied:
            "在系统设置中允许云中札记发送通知"
        case .notDetermined:
            "到期前，准时提醒你"
        @unknown default:
            ""
        }
    }

    func refresh() async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
        pendingCount = await NotificationScheduler.pendingCount()
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        guard !isRequesting else { return isUsable }
        isRequesting = true
        defer { isRequesting = false }
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound])
            await refresh()
            lastErrorMessage = granted ? nil : "通知权限未开启。你可以在系统设置里重新允许。"
            return granted
        } catch {
            lastErrorMessage = "无法请求通知权限：\(error.localizedDescription)"
            await refresh()
            return false
        }
    }

    func sync(tasks: [TaskItem], now: Date = .now) async {
        let settings = await center.notificationSettings()
        authorizationStatus = settings.authorizationStatus
        guard isUsable else {
            pendingCount = 0
            return
        }
        let descriptors = NotificationScheduler.descriptors(from: tasks, now: now)
        pendingCount = await NotificationScheduler.replacePending(with: descriptors, now: now)
    }

    @discardableResult
    func requestAuthorizationAndSync(tasks: [TaskItem], now: Date = .now) async -> Bool {
        let granted = await requestAuthorization()
        await sync(tasks: tasks, now: now)
        return granted
    }

    func openSystemSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }
}
