import AppKit
import ShixuCore
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            Self.keepWindowsReachable()
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        // Saved window positions can become stale after a display layout changes.
        // Only intervene when a normal window would otherwise land entirely off-screen.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            Self.keepWindowsReachable()
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private static func keepWindowsReachable() {
        guard !NSScreen.screens.isEmpty else { return }
        for window in NSApp.windows where window.isVisible && !window.isMiniaturized && !window.isSheet {
            guard window.styleMask.contains(.titled) else { continue }
            let hasVisiblePart = NSScreen.screens.contains { screen in
                screen.visibleFrame.intersection(window.frame).width >= 120
                    && screen.visibleFrame.intersection(window.frame).height >= 80
            }
            if !hasVisiblePart {
                window.center()
            }
        }
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        guard
            let raw = response.notification.request.content.userInfo["taskID"] as? String,
            let id = UUID(uuidString: raw)
        else { return }
        await MainActor.run {
            DeepLinkInbox.shared.deliver(.task(id))
        }
    }
}
