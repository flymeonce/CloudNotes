import Foundation

/// The in-app appearance preference shown under 设置 → 外观.
/// Missing or unrecognized stored values always fall back to following macOS.
public enum ShixuAppearance: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    public static let defaultsKey = "yunzhong.appearance.v1"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .system: "跟随系统"
        case .light: "浅色"
        case .dark: "深色"
        }
    }

    public var symbolName: String {
        switch self {
        case .system: "desktopcomputer"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }

    public static func stored(in defaults: UserDefaults) -> ShixuAppearance {
        guard
            let raw = defaults.string(forKey: defaultsKey),
            let appearance = ShixuAppearance(rawValue: raw)
        else {
            return .system
        }
        return appearance
    }

    public static func save(_ appearance: ShixuAppearance, in defaults: UserDefaults) {
        defaults.set(appearance.rawValue, forKey: defaultsKey)
    }
}
