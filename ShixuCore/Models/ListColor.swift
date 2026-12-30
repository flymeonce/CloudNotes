import SwiftUI

public enum ListColor: String, CaseIterable, Codable, Sendable, Identifiable {
    case ink
    case slate
    case stone
    case sand
    case mist
    case rose
    case coral
    case amber
    case mint
    case sky

    public var id: String { rawValue }

    private var swatches: (light: UInt32, dark: UInt32) {
        switch self {
        case .ink: (0x222220, 0xF2F0E8)
        case .slate: (0x425568, 0xA9C0D2)
        case .stone: (0x6B5238, 0xD0B69B)
        case .sand: (0x87652F, 0xE0C18A)
        case .mist: (0x63507A, 0xC8B8DD)
        case .rose: (0xD44D79, 0xF4A7C2)
        case .coral: (0xDD5A45, 0xFFB09E)
        case .amber: (0xC2780B, 0xF4C56A)
        case .mint: (0x1B9468, 0x8ADCB1)
        case .sky: (0x2479CC, 0x83C8FF)
        }
    }

    /// List accents adapt to the system light/dark paper colours.
    public var color: Color {
        Color.shixuAdaptive(light: swatches.light, dark: swatches.dark)
    }

    /// The frosted sidebar follows the active light/dark appearance, so its list
    /// dots use the same adaptive swatch as the rest of the window.
    public var sidebarColor: Color {
        color
    }

    public var name: String {
        switch self {
        case .ink: "墨黑"
        case .slate: "石墨蓝"
        case .stone: "岩棕"
        case .sand: "暖砂"
        case .mist: "雾紫"
        case .rose: "樱粉"
        case .coral: "珊瑚"
        case .amber: "琥珀"
        case .mint: "薄荷"
        case .sky: "晴空"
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
