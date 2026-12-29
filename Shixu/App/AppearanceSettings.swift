import AppKit
import Observation
import ShixuCore

/// Owns the persisted 外观 preference and applies it to every window of the app.
/// Assigning `nil` for 跟随系统 lets AppKit keep tracking live macOS appearance changes.
@MainActor
@Observable
final class AppearanceSettings {
    @ObservationIgnored private let defaults: UserDefaults

    var selection: ShixuAppearance {
        didSet {
            guard selection != oldValue else { return }
            ShixuAppearance.save(selection, in: defaults)
            apply()
        }
    }

    init(defaults: UserDefaults = SharedStore.sharedDefaults()) {
        self.defaults = defaults
        self.selection = ShixuAppearance.stored(in: defaults)
    }

    func apply() {
        let application = NSApplication.shared
        switch selection {
        case .system:
            application.appearance = nil
        case .light:
            application.appearance = NSAppearance(named: .aqua)
        case .dark:
            application.appearance = NSAppearance(named: .darkAqua)
        }
    }
}
