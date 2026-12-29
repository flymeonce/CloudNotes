import AppIntents
import ShixuCore
import SwiftData
import SwiftUI

@main
struct ShixuApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store: TaskStore
    @State private var router: AppRouter
    @State private var reminders: ReminderCenter
    @State private var appearance: AppearanceSettings

    init() {
        let container: ModelContainer
        do {
            container = try SharedStore.makeContainer()
        } catch {
            fatalError("无法打开云中札记的本地数据库：\(error.localizedDescription)")
        }
        let store = TaskStore(
            container: container,
            defaults: SharedStore.sharedDefaults(),
            seedSamples: true
        )
        _store = State(initialValue: store)
        _router = State(initialValue: AppRouter())
        _reminders = State(initialValue: ReminderCenter())
        let appearance = AppearanceSettings()
        appearance.apply()
        _appearance = State(initialValue: appearance)
    }

    var body: some Scene {
        // A single Window scene keeps widget deep links on the one main window.
        // WindowGroup creates a new window for every incoming yunzhong:// URL.
        Window("云中札记", id: "main") {
            RootView()
                .environment(store)
                .environment(router)
                .environment(reminders)
                .environment(appearance)
        }
        .defaultSize(width: 1280, height: 820)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .commands {
            ShixuCommands()
        }

        Settings {
            SettingsView()
                .environment(store)
                .environment(router)
                .environment(reminders)
                .environment(appearance)
        }
    }
}
