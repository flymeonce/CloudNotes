import AppKit
import SwiftUI

public extension Color {
    init(shixuHex hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }

    static func shixuAdaptive(
        light: UInt32,
        lightAlpha: Double = 1,
        dark: UInt32,
        darkAlpha: Double = 1
    ) -> Color {
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return NSColor(shixuHex: isDark ? dark : light, alpha: isDark ? darkAlpha : lightAlpha)
        }))
    }

    // MARK: Canvas

    static let shixuPaper = shixuAdaptive(light: 0xF6F5F1, dark: 0x121211)
    static let shixuPaperRaised = shixuAdaptive(light: 0xFCFBF8, dark: 0x1B1B19)
    static let shixuSurface = shixuAdaptive(light: 0xECEBE6, dark: 0x232321)
    static let shixuSurfaceStrong = shixuAdaptive(light: 0xE1DFD9, dark: 0x2E2D2A)
    static let shixuHairline = shixuAdaptive(light: 0xDCDAD3, dark: 0x34332F)
    static let shixuRowHover = shixuAdaptive(light: 0xEFEEE9, dark: 0x1D1D1B)
    static let shixuRowSelected = shixuAdaptive(light: 0xE5E3DC, dark: 0x2A2A27)

    // MARK: Type

    static let shixuInk = shixuAdaptive(light: 0x171716, dark: 0xF3F1EA)
    static let shixuInkSecondary = shixuAdaptive(light: 0x62615C, dark: 0xA7A49C)
    static let shixuInkTertiary = shixuAdaptive(light: 0x8B8982, dark: 0x78766F)

    // MARK: Signals

    /// Black on paper, warm white on ink. Used for solid controls and focus marks.
    static let shixuAccent = shixuAdaptive(light: 0x1C1C1A, dark: 0xF2F0E8)
    static let shixuAccentInk = shixuAdaptive(light: 0xF9F8F3, dark: 0x151514)
    static let shixuBrand = shixuAdaptive(light: 0x262624, dark: 0xEAE8E0)
    static let shixuDanger = shixuAdaptive(light: 0xB54F41, dark: 0xE98F7D)
    static let shixuDangerSoft = shixuAdaptive(light: 0xF2E3DE, dark: 0x3A2420)
    static let shixuWarning = shixuAdaptive(light: 0x6D6555, dark: 0xBDB29B)

    // MARK: Sidebar (drawn over the adaptive system sidebar material)

    static let shixuSidebarText = shixuAdaptive(light: 0x1D1C1A, dark: 0xF3F1EA)
    static let shixuSidebarSecondary = shixuAdaptive(light: 0x5F5C57, dark: 0xBDBAB2)
    static let shixuSidebarMuted = shixuAdaptive(light: 0x716E67, dark: 0x96938B)
    static let shixuSidebarHover = shixuAdaptive(
        light: 0x1C1C1A, lightAlpha: 0.065,
        dark: 0xF4F2EA, darkAlpha: 0.085
    )
    static let shixuSidebarLine = shixuAdaptive(
        light: 0x1C1C1A, lightAlpha: 0.1,
        dark: 0xF4F2EA, darkAlpha: 0.1
    )
    static let shixuSidebarSelection = shixuAdaptive(light: 0x1D1C1A, dark: 0xF4F2EA)
    static let shixuSidebarSelectionText = shixuAdaptive(light: 0xF9F8F4, dark: 0x181817)

    // MARK: Light marks on permanently dark surfaces

    static let shixuChalk = Color(shixuHex: 0xF4F2EA)
    static let shixuChalkInk = Color(shixuHex: 0x181817)

    // MARK: Signature time ribbon

    static let shixuRibbon = shixuAdaptive(light: 0x1B1B19, dark: 0x232321)
    static let shixuRibbonText = Color(shixuHex: 0xF4F2EA)
    static let shixuRibbonSecondary = shixuAdaptive(light: 0xA5A29A, dark: 0xA7A49C)
    static let shixuRibbonLine = shixuAdaptive(light: 0x41403C, dark: 0x4A4843)

    // MARK: Widget (follows the system light/dark appearance)

    static let shixuWidgetBackground = shixuAdaptive(light: 0xF6F5F1, dark: 0x050505)
    static let shixuWidgetText = shixuAdaptive(light: 0x181816, dark: 0xF4F2EA)
    static let shixuWidgetSecondaryText = shixuAdaptive(light: 0x6A665E, dark: 0xA7A39A)
    static let shixuWidgetHairline = shixuAdaptive(light: 0xD6D3CA, dark: 0x292825)
    static let shixuWidgetInk = shixuAdaptive(light: 0x1C1C1A, dark: 0xF2F0E8)
    static let shixuWidgetInverseText = shixuAdaptive(light: 0xF9F8F3, dark: 0x171716)
    static let shixuWidgetDanger = shixuAdaptive(light: 0xB54F41, dark: 0xE89582)
}

public extension NSColor {
    convenience init(shixuHex hex: UInt32, alpha: CGFloat = 1) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255
        let green = CGFloat((hex >> 8) & 0xFF) / 255
        let blue = CGFloat(hex & 0xFF) / 255
        self.init(srgbRed: red, green: green, blue: blue, alpha: alpha)
    }
}

public extension Font {
    static func shixuDisplay(size: CGFloat, weight: Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func shixuUI(size: CGFloat, weight: Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }
}

public enum ShixuMetrics {
    public static let sidebarWidth: CGFloat = 236
    public static let inspectorWidth: CGFloat = 348
    public static let cornerLarge: CGFloat = 20
    public static let cornerMedium: CGFloat = 14
    public static let cornerSmall: CGFloat = 9
}
