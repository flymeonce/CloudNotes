import SwiftUI
import ShixuCore
import WidgetKit

struct SettingsView: View {
    @Environment(TaskStore.self) private var store
    @Environment(ReminderCenter.self) private var reminders
    @Environment(AppearanceSettings.self) private var appearance

    @State private var didRefreshWidgets = false

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 22) {
                header
                appearanceCard
                notificationCard
                widgetCard
                dataCard
                shortcutsCard
                footer
            }
            .padding(28)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.shixuPaper)
        .frame(width: 548, height: 642)
        .task { await reminders.refresh() }
    }

    private var header: some View {
        HStack(spacing: 12) {
            ShixuLogoMark(size: 38)
            VStack(alignment: .leading, spacing: 1) {
                Text("云中札记")
                    .font(.shixuDisplay(size: 24))
                    .foregroundStyle(Color.shixuInk)
                Text("设置 · 所有数据只在这台 Mac 上")
                    .font(.shixuUI(size: 11.5))
                    .foregroundStyle(Color.shixuInkSecondary)
            }
            Spacer()
        }
    }

    private var appearanceCard: some View {
        SettingsCard(title: "外观", systemImage: "circle.lefthalf.filled") {
            HStack(spacing: 10) {
                ForEach(ShixuAppearance.allCases) { option in
                    AppearanceOptionButton(
                        option: option,
                        isSelected: appearance.selection == option
                    ) {
                        withAnimation(.easeOut(duration: 0.16)) {
                            appearance.selection = option
                        }
                    }
                }
            }
        }
    }

    private var notificationCard: some View {
        SettingsCard(title: "到期提醒", systemImage: "bell") {
            VStack(alignment: .leading, spacing: 11) {
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: reminders.isUsable ? "checkmark.circle.fill" : (reminders.isDenied ? "bell.slash.fill" : "bell.badge"))
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(reminders.isUsable ? Color.shixuBrand : Color.shixuInkSecondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(reminders.statusTitle)
                            .font(.shixuUI(size: 13.5, weight: .semibold))
                            .foregroundStyle(Color.shixuInk)
                        Text(notificationDetail)
                            .font(.shixuUI(size: 11.5))
                            .foregroundStyle(Color.shixuInkSecondary)
                    }
                    Spacer()
                    notificationAction
                }
                Text("每个设了提醒的任务只会送出一次本地通知。完成任务、修改时间或删除任务后，提醒会自动跟着更新。")
                    .font(.shixuUI(size: 11.5))
                    .foregroundStyle(Color.shixuInkTertiary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var notificationDetail: String {
        switch reminders.authorizationStatus {
        case .authorized, .provisional:
            reminders.pendingCount > 0 ? "\(reminders.pendingCount) 个提醒已排期" : "还没有待送出的提醒"
        case .denied:
            "在系统设置里允许云中札记发送通知"
        case .notDetermined:
            "允许后，已设置时间的提醒会自动排期"
        @unknown default:
            ""
        }
    }

    @ViewBuilder
    private var notificationAction: some View {
        if reminders.isUsable {
            Button("刷新") {
                Task { await reminders.sync(tasks: store.tasks) }
            }
            .buttonStyle(ShixuQuietButtonStyle())
        } else if reminders.isDenied {
            Button("打开系统设置") {
                reminders.openSystemSettings()
            }
            .buttonStyle(ShixuQuietButtonStyle())
        } else {
            Button(reminders.isRequesting ? "请求中…" : "允许通知") {
                Task { _ = await reminders.requestAuthorizationAndSync(tasks: store.tasks) }
            }
            .buttonStyle(ShixuPrimaryButtonStyle())
            .disabled(reminders.isRequesting)
        }
    }

    private var widgetCard: some View {
        SettingsCard(title: "桌面小组件", systemImage: "square.grid.2x2") {
            VStack(alignment: .leading, spacing: 11) {
                Text("在桌面空白处点按右键，选择「编辑小组件…」，找到「云中札记」，就能把今天的时间线放到桌面上。")
                    .font(.shixuUI(size: 12))
                    .foregroundStyle(Color.shixuInkSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 10) {
                    Button {
                        WidgetCenter.shared.reloadAllTimelines()
                        didRefreshWidgets = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                            didRefreshWidgets = false
                        }
                    } label: {
                        Label(didRefreshWidgets ? "已请求刷新" : "刷新小组件", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(ShixuQuietButtonStyle())
                    .disabled(didRefreshWidgets)

                    Text("小组件里的圆圈可以直接完成任务，不必先打开云中札记。")
                        .font(.shixuUI(size: 11))
                        .foregroundStyle(Color.shixuInkTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var dataCard: some View {
        SettingsCard(title: "本地数据", systemImage: "internaldrive") {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 20) {
                    dataStat(value: "\(store.tasks.count)", label: "项任务")
                    dataStat(value: "\(store.tasks.filter(\.isCompleted).count)", label: "项已完成")
                    dataStat(value: "\(store.lists.count)", label: "个清单")
                    Spacer()
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("SwiftData 数据库位于\(SharedStore.storageLabel)：")
                        .font(.shixuUI(size: 11))
                        .foregroundStyle(Color.shixuInkTertiary)
                    Text(SharedStore.storePathDescription())
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Color.shixuInkSecondary)
                        .lineLimit(2)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                }
                Text("没有账号，没有服务器，也没有网络请求。应用与小组件读取同一个本地数据库。")
                    .font(.shixuUI(size: 11.5))
                    .foregroundStyle(Color.shixuInkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var shortcutsCard: some View {
        SettingsCard(title: "键盘快捷键", systemImage: "command") {
            VStack(spacing: 7) {
                shortcutRow(keys: "⌘ N", description: "新建任务")
                shortcutRow(keys: "⌘ F", description: "聚焦搜索")
                shortcutRow(keys: "⌘ I", description: "显示或隐藏任务详情")
                shortcutRow(keys: "esc", description: "关闭任务详情或弹窗")
            }
        }
    }

    private var footer: some View {
        HStack {
            Text("云中札记 \(appVersion)  ·  为 macOS 而生")
                .font(.shixuUI(size: 10.5))
                .foregroundStyle(Color.shixuInkTertiary)
            Spacer()
            Text("SwiftUI · SwiftData · WidgetKit")
                .font(.shixuUI(size: 10.5))
                .foregroundStyle(Color.shixuInkTertiary)
        }
        .padding(.top, 2)
    }

    /// Keep the footer in sync with MARKETING_VERSION in project.yml.
    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "开发版"
    }

    private func dataStat(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value)
                .font(.shixuDisplay(size: 22, weight: .semibold))
                .foregroundStyle(Color.shixuInk)
                .monospacedDigit()
            Text(label)
                .font(.shixuUI(size: 10.5))
                .foregroundStyle(Color.shixuInkTertiary)
        }
    }

    private func shortcutRow(keys: String, description: String) -> some View {
        HStack {
            Text(description)
                .font(.shixuUI(size: 12))
                .foregroundStyle(Color.shixuInkSecondary)
            Spacer()
            Text(keys)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(Color.shixuInk)
                .padding(.horizontal, 7)
                .frame(height: 23)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.shixuSurface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .stroke(Color.shixuHairline, lineWidth: 1)
                        )
                )
        }
    }
}

private struct AppearanceOptionButton: View {
    let option: ShixuAppearance
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: option.symbolName)
                    .font(.system(size: 18, weight: .regular))
                    .frame(height: 22)
                Text(option.title)
                    .font(.shixuUI(size: 13, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? Color.shixuInk : Color.shixuInkSecondary)
            .frame(maxWidth: .infinity)
            .frame(height: 80)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(background)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(isSelected ? Color.shixuInk.opacity(0.42) : Color.clear, lineWidth: 1.2)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .shixuPointingHand()
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.14), value: isHovering)
        .help("切换为\(option.title)")
        .accessibilityLabel(option.title)
        .accessibilityValue(isSelected ? "已选择" : "未选择")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var background: Color {
        if isSelected {
            return Color.shixuSurfaceStrong.opacity(0.8)
        }
        return Color.shixuSurface.opacity(isHovering ? 0.9 : 0.55)
    }
}

private struct SettingsCard<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: systemImage)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.shixuInkSecondary)
                    .frame(width: 16)
                Text(title)
                    .font(.shixuUI(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color.shixuInk)
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.shixuSurface.opacity(0.45))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.shixuHairline, lineWidth: 1)
                )
        )
    }
}
