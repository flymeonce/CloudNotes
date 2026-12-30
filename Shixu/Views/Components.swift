import AppKit
import SwiftUI

// MARK: Window chrome

/// A transparent background that lets the person drag the window from quiet header space.
struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        DraggingView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class DraggingView: NSView {
        override var mouseDownCanMoveWindow: Bool { true }
    }
}

// MARK: Pointer

extension View {
    /// Shows the macOS pointing-hand cursor while the pointer is over a clickable view.
    @ViewBuilder
    func shixuPointingHand(_ isActive: Bool = true) -> some View {
        if isActive {
            modifier(ShixuPointingHandModifier())
        } else {
            self
        }
    }
}

private struct ShixuPointingHandModifier: ViewModifier {
    @State private var regionID = UUID()

    func body(content: Content) -> some View {
        content
            .onHover { isInside in
                ShixuPointerCursorController.shared.setHovered(regionID, isInside)
            }
            .onDisappear {
                ShixuPointerCursorController.shared.setHovered(regionID, false)
            }
    }
}

/// SwiftUI resets the cursor while controls update their hover state, so keep the
/// hand cursor active while any registered clickable region is under the pointer.
@MainActor
private final class ShixuPointerCursorController {
    static let shared = ShixuPointerCursorController()

    private var hoveredRegions: Set<UUID> = []
    private var cursorTimer: Timer?
    private var resignationObserver: NSObjectProtocol?

    private init() {
        resignationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.reset()
            }
        }
    }

    func setHovered(_ id: UUID, _ isHovered: Bool) {
        if isHovered {
            hoveredRegions.insert(id)
            startCursor()
        } else {
            hoveredRegions.remove(id)
            guard hoveredRegions.isEmpty else { return }
            // Moving directly between two controls briefly empties the set;
            // defer the reset so the hand cursor does not flicker.
            DispatchQueue.main.async { [weak self] in
                guard let self, self.hoveredRegions.isEmpty else { return }
                self.stopCursor()
            }
        }
    }

    private func startCursor() {
        if NSCursor.current !== NSCursor.pointingHand {
            NSCursor.pointingHand.set()
        }
        guard cursorTimer == nil else { return }
        let timer = Timer(timeInterval: 0.03, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.hoveredRegions.isEmpty else { return }
                if NSCursor.current !== NSCursor.pointingHand {
                    NSCursor.pointingHand.set()
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        cursorTimer = timer
    }

    private func stopCursor() {
        cursorTimer?.invalidate()
        cursorTimer = nil
        if NSCursor.current !== NSCursor.arrow {
            NSCursor.arrow.set()
        }
    }

    private func reset() {
        hoveredRegions.removeAll()
        stopCursor()
    }
}

/// Native macOS sidebar glass. The material follows the window's effective
/// appearance; making the window non-opaque lets `.behindWindow` blur the desktop
/// and whatever sits behind 云中札记 instead of flattening into a solid fill.
struct ShixuSidebarMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = SidebarEffectView()
        configure(view)
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        configure(nsView)
    }

    private func configure(_ view: NSVisualEffectView) {
        view.material = .sidebar
        view.blendingMode = .behindWindow
        view.state = .followsWindowActiveState
        view.isEmphasized = false
    }

    private final class SidebarEffectView: NSVisualEffectView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            window.isOpaque = false
            window.backgroundColor = .clear
        }
    }
}

// MARK: Brand

struct ShixuLogoMark: View {
    var size: CGFloat = 32

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(Color.shixuChalk)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 0.5)
                )
            Canvas { context, canvasSize in
                // Match docs/icon/yunzhong-zaji-icon.svg: the 824pt squircle
                // maps to the full badge, with the glyph drawn in 1024 space.
                let scale = canvasSize.width / 824
                context.translateBy(x: -100 * scale, y: -100 * scale)
                context.scaleBy(x: scale, y: scale)
                context.stroke(
                    Self.glyph,
                    with: .color(Color.shixuChalkInk),
                    style: StrokeStyle(lineWidth: 48, lineCap: .round, lineJoin: .round)
                )
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    /// “札”字字标：木字旁横画微拱，竖弯钩收笔回卷成云。
    private static var glyph: Path {
        var path = Path()
        path.move(to: CGPoint(x: 377.5, y: 320))
        path.addLine(to: CGPoint(x: 377.5, y: 704))

        path.move(to: CGPoint(x: 261.5, y: 503))
        path.addCurve(
            to: CGPoint(x: 498.5, y: 501),
            control1: CGPoint(x: 321.5, y: 491),
            control2: CGPoint(x: 443.5, y: 491)
        )

        path.move(to: CGPoint(x: 377.5, y: 497))
        path.addCurve(
            to: CGPoint(x: 289.5, y: 600),
            control1: CGPoint(x: 351.5, y: 530),
            control2: CGPoint(x: 318.5, y: 566)
        )

        path.move(to: CGPoint(x: 377.5, y: 497))
        path.addCurve(
            to: CGPoint(x: 465.5, y: 592),
            control1: CGPoint(x: 409.5, y: 530),
            control2: CGPoint(x: 439.5, y: 562)
        )

        path.move(to: CGPoint(x: 608.5, y: 320))
        path.addLine(to: CGPoint(x: 608.5, y: 550))
        path.addCurve(
            to: CGPoint(x: 683.5, y: 672),
            control1: CGPoint(x: 608.5, y: 628),
            control2: CGPoint(x: 637.5, y: 672)
        )
        path.addCurve(
            to: CGPoint(x: 761.5, y: 597),
            control1: CGPoint(x: 724.5, y: 672),
            control2: CGPoint(x: 750.5, y: 637)
        )
        path.addCurve(
            to: CGPoint(x: 730.5, y: 555),
            control1: CGPoint(x: 769.5, y: 568),
            control2: CGPoint(x: 750.5, y: 548)
        )
        path.addCurve(
            to: CGPoint(x: 728.5, y: 585),
            control1: CGPoint(x: 716.5, y: 560),
            control2: CGPoint(x: 715.5, y: 580)
        )
        return path
    }
}

struct EmptyStateArtwork: View {
    var tint: Color = .shixuBrand

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.shixuHairline, lineWidth: 1)
                .frame(width: 88, height: 88)
            Circle()
                .trim(from: 0.05, to: 0.74)
                .stroke(tint.opacity(0.7), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-64))
                .frame(width: 64, height: 64)
            Image(systemName: "checkmark")
                .font(.system(size: 23, weight: .semibold))
                .foregroundStyle(tint)
            Circle()
                .fill(Color.shixuAccent)
                .frame(width: 10, height: 10)
                .overlay(Circle().stroke(Color.shixuPaper, lineWidth: 2))
                .offset(x: 32, y: -26)
        }
        .accessibilityHidden(true)
    }
}

// MARK: Check control

struct ShixuCheckButton: View {
    let isOn: Bool
    var tint: Color = .shixuBrand
    var size: CGFloat = 21
    var accessibilityLabel: String = "切换完成状态"
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(isOn ? tint : Color.clear)
                Circle()
                    .strokeBorder(
                        tint,
                        lineWidth: 1.5
                    )
                if isOn {
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.48, weight: .bold))
                        .foregroundStyle(Color.shixuAccentInk)
                        .accessibilityHidden(true)
                        .transition(.scale(scale: 0.5).combined(with: .opacity))
                }
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
            .scaleEffect(isHovering ? 1.06 : 1)
        }
        .buttonStyle(.plain)
        .shixuPointingHand()
        .onHover { isHovering = $0 }
        .animation(.snappy(duration: 0.22), value: isOn)
        .animation(.easeOut(duration: 0.12), value: isHovering)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(isOn ? "已完成" : "未完成")
    }
}

// MARK: Buttons

struct ShixuPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        ShixuPrimaryButtonBody(configuration: configuration)
    }
}

private struct ShixuPrimaryButtonBody: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovering = false

    var body: some View {
        configuration.label
            .font(.shixuUI(size: 13, weight: .semibold))
            .foregroundStyle(Color.shixuAccentInk)
            .padding(.horizontal, 13)
            .frame(height: 34)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.shixuAccent.opacity(isEnabled ? 1 : 0.45))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.white.opacity(isHovering ? 0.35 : 0.08), lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .onHover { isHovering = $0 }
            .shixuPointingHand(isEnabled)
            .animation(.easeOut(duration: 0.14), value: isHovering)
            .animation(.snappy(duration: 0.16), value: configuration.isPressed)
    }
}

struct ShixuQuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        ShixuQuietButtonBody(configuration: configuration)
    }
}

private struct ShixuQuietButtonBody: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovering = false

    var body: some View {
        configuration.label
            .font(.shixuUI(size: 12.5, weight: .medium))
            .foregroundStyle(Color.shixuInk.opacity(isEnabled ? 0.86 : 0.38))
            .padding(.horizontal, 10)
            .frame(height: 30)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isHovering ? Color.shixuSurface : Color.clear)
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
            .onHover { isHovering = $0 }
            .shixuPointingHand(isEnabled)
            .animation(.easeOut(duration: 0.12), value: isHovering)
    }
}

struct ShixuIconButtonStyle: ButtonStyle {
    var inSidebar = false
    var size: CGFloat = 30

    func makeBody(configuration: Configuration) -> some View {
        ShixuIconButtonBody(configuration: configuration, inSidebar: inSidebar, size: size)
    }
}

private struct ShixuIconButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let inSidebar: Bool
    let size: CGFloat
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovering = false

    var body: some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(inSidebar ? Color.shixuSidebarSecondary : Color.shixuInkSecondary)
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        inSidebar
                            ? (isHovering ? Color.shixuSidebarHover : Color.clear)
                            : Color.shixuSurface.opacity(isHovering ? 1 : 0)
                    )
            )
            .opacity(configuration.isPressed ? 0.65 : 1)
            .onHover { isHovering = $0 }
            .shixuPointingHand(isEnabled)
            .animation(.easeOut(duration: 0.12), value: isHovering)
    }
}

struct ShixuChipButtonStyle: ButtonStyle {
    var isSelected = false

    func makeBody(configuration: Configuration) -> some View {
        ShixuChipButtonBody(configuration: configuration, isSelected: isSelected)
    }
}

private struct ShixuChipButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let isSelected: Bool
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovering = false

    var body: some View {
        configuration.label
            .font(.shixuUI(size: 11.5, weight: .medium))
            .foregroundStyle(isSelected ? Color.shixuAccentInk : Color.shixuInkSecondary)
            .padding(.horizontal, 9)
            .frame(height: 25)
            .background(
                Capsule()
                    .fill(isSelected ? Color.shixuAccent : (isHovering ? Color.shixuSurfaceStrong : Color.shixuSurface))
            )
            .opacity(configuration.isPressed ? 0.72 : 1)
            .onHover { isHovering = $0 }
            .shixuPointingHand(isEnabled)
            .animation(.easeOut(duration: 0.12), value: isHovering)
    }
}

// MARK: Small pieces

struct CountBadge: View {
    let count: Int
    var tone: Tone = .sidebar

    enum Tone {
        case sidebar
        case sidebarSelected
        case paper
    }

    var body: some View {
        Text(count > 99 ? "99+" : "\(count)")
            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(foreground)
            .padding(.horizontal, 6)
            .frame(minWidth: 20, minHeight: 18)
            .background(Capsule().fill(background))
            .accessibilityLabel("\(count) 项")
    }

    private var foreground: Color {
        switch tone {
        case .sidebar: .shixuSidebarSecondary
        case .sidebarSelected: .shixuSidebarSelectionText
        case .paper: .shixuInkSecondary
        }
    }

    private var background: Color {
        switch tone {
        case .sidebar: Color.shixuSidebarText.opacity(0.07)
        case .sidebarSelected: Color.shixuSidebarSelectionText.opacity(0.12)
        case .paper: .shixuSurface
        }
    }
}

struct ListDot: View {
    let color: Color
    var size: CGFloat = 7
    var ringed = false

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .overlay {
                if ringed {
                    Circle().stroke(Color.shixuPaper, lineWidth: 2).padding(-2)
                }
            }
    }
}

struct SubtleDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.shixuHairline)
            .frame(height: 1)
    }
}

struct TinyBell: View {
    var body: some View {
        Image(systemName: "bell.fill")
            .font(.system(size: 9.5, weight: .medium))
            .accessibilityLabel("已设置提醒")
    }
}

// MARK: Layout & controls

struct ShixuFlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widestRow: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            widestRow = max(widestRow, x + size.width)
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: widestRow, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: x, y: y),
                anchor: .topLeading,
                proposal: ProposedViewSize(size)
            )
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

/// A compact switch that keeps the citron language of the rest of the app.
struct ShixuSwitchToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.18)) {
                configuration.isOn.toggle()
            }
        } label: {
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule()
                    .fill(configuration.isOn ? Color.shixuAccent : Color.shixuSurfaceStrong)
                    .overlay(
                        Capsule()
                            .stroke(
                                configuration.isOn ? Color.shixuAccent.opacity(0.4) : Color.shixuHairline,
                                lineWidth: 1
                            )
                    )
                Circle()
                    .fill(configuration.isOn ? Color.shixuAccentInk : Color.shixuInkTertiary)
                    .frame(width: 13, height: 13)
                    .padding(3)
            }
            .frame(width: 32, height: 19)
            .frame(width: 38, height: 28)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .shixuPointingHand()
        .accessibilityValue(configuration.isOn ? "开启" : "关闭")
    }
}
