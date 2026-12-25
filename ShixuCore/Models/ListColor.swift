import SwiftUI

public enum ListColor: String, CaseIterable, Codable, Sendable, Identifiable {
    case ink
    case slate
    case stone
    case sand
    case mist

    public var id: String { rawValue }

    private var swatches: (light: UInt32, dark: UInt32) {
        switch self {
        case .ink: (0x222220, 0xF2F0E8)
        case .slate: (0x425568, 0xA9C0D2)
        case .stone: (0x6B5238, 0xD0B69B)
        case .sand: (0x87652F, 0xE0C18A)
        case .mist: (0x63507A, 0xC8B8DD)
        }
    }

    /// List accents adapt to the system light/dark paper colours.
    public var color: Color {
        Color.shixuAdaptive(light: swatches.light, dark: swatches.dark)
    }

    /// The sidebar is permanently dark in both system appearances, so its list
    /// dots always need the light swatch instead of the light-mode colour.
    public var sidebarColor: Color {
        Color(shixuHex: swatches.dark)
    }

    public var name: String {
        switch self {
        case .ink: "墨黑"
        case .slate: "石墨蓝"
        case .stone: "岩棕"
        case .sand: "暖砂"
        case .mist: "雾紫"
        }
    }
}

public enum TaskPriority: Int, CaseIterable, Codable, Sendable, Identifiable {
    case none = 0
    case low = 1
    case medium = 2
    case high = 3

    public var id: Int { rawValue }

    public var label: String {
        switch self {
        case .none: "无"
        case .low: "低"
        case .medium: "中"
        case .high: "高"
        }
    }

    public var symbolName: String? {
        switch self {
        case .none: nil
        case .low: "arrow.down"
        case .medium: "minus"
        case .high: "exclamationmark"
        }
    }

    public var color: Color {
        switch self {
        case .none, .low: .shixuInkTertiary
        case .medium: .shixuInkSecondary
        case .high: .shixuInk
        }
    }
}
