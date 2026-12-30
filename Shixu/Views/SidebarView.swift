import SwiftUI
import ShixuCore

struct SidebarView: View {
    @Environment(TaskStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(ReminderCenter.self) private var reminders
    @Environment(\.openSettings) private var openSettings

    @State private var now = Date.now
    @State private var listEditor: ListEditorRequest?
    @State private var listToDelete: TaskList?

    private var counts: SidebarCounts {
        TaskQueries.counts(allTasks: store.tasks, lists: store.lists, now: now)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            brandHeader

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 3) {
                    sectionLabel("我的时间")
                        .padding(.leading, 10)
                        .padding(.bottom, 6)

                    ForEach(SmartView.allCases) { view in
                        SidebarRowButton(
                            title: view.title,
                            count: counts.count(for: .smart(view)),
                            isSelected: router.selection == .smart(view),
                            action: { select(.smart(view)) }
                        ) {
                            Image(systemName: view.symbolName)
                                .font(.system(size: 13.5, weight: .medium))
                                .frame(width: 19)
                        }
                    }

                    HStack {
                        sectionLabel("清单")
                        Spacer()
                        Button {
                            listEditor = ListEditorRequest(listID: nil)
                        } label: {
                            Image(systemName: "plus")
                        }
                        .buttonStyle(ShixuIconButtonStyle(inSidebar: true, size: 24))
                        .help("新建清单")
                        .accessibilityLabel("新建清单")
                    }
                    .padding(.leading, 10)
                    .padding(.trailing, 4)
                    .padding(.top, 24)
                    .padding(.bottom, 6)

                    ForEach(store.lists) { list in
                        SidebarRowButton(
                            title: list.name,
                            count: counts.lists[list.id] ?? 0,
                            isSelected: router.selection == .list(list.id),
                            action: { select(.list(list.id)) }
                        ) {
                            ListDot(color: list.color.sidebarColor, size: 9)
                                .frame(width: 19)
                        }
                        .contextMenu {
                            Button("重命名或更改颜色…") {
                                listEditor = ListEditorRequest(listID: list.id)
                            }
                            if !list.isInbox {
                                Divider()
                                Button("删除清单…", role: .destructive) {
                                    listToDelete = list
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 13)
                .padding(.top, 4)
                .padding(.bottom, 22)
            }

            footer
        }
        .foregroundStyle(Color.shixuSidebarText)
        .background {
            ShixuSidebarMaterial()
                .ignoresSafeArea()
        }
        .sheet(item: $listEditor) { request in
            ListEditorSheet(request: request)
                .environment(store)
                .environment(router)
        }
        .alert(
            "删除清单「\(listToDelete?.name ?? "")」？",
            isPresented: Binding(
                get: { listToDelete != nil },
                set: { if !$0 { listToDelete = nil } }
            )
        ) {
            Button("删除", role: .destructive) {
                guard let list = listToDelete else { return }
                let wasSelected = router.selection == .list(list.id)
                store.deleteList(list)
                if wasSelected { router.selection = .smart(.today) }
                listToDelete = nil
            }
            Button("取消", role: .cancel) {
                listToDelete = nil
            }
        } message: {
            Text("清单里的任务会移到「\(store.inbox?.name ?? "收集箱")」，不会丢失。")
        }
        .task {
            while !Task.isCancelled {
                now = .now
                try? await Task.sleep(nanoseconds: 30_000_000_000)
            }
        }
    }

    private var brandHeader: some View {
        HStack(spacing: 10) {
            ShixuLogoMark(size: 31)
            VStack(alignment: .leading, spacing: 0) {
                Text("云中札记")
                    .font(.shixuDisplay(size: 22, weight: .semibold))
                    .foregroundStyle(Color.shixuSidebarText)
                Text("把今天安放好")
                    .font(.shixuUI(size: 10.5, weight: .regular))
                    .foregroundStyle(Color.shixuSidebarMuted)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.top, 53)
        .padding(.bottom, 22)
        .background(WindowDragArea())
    }

    private var footer: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.shixuSidebarLine)
                .frame(height: 1)
                .padding(.horizontal, 16)
                .padding(.bottom, 10)

            HStack(alignment: .center, spacing: 8) {
                reminderStatus
                Spacer(minLength: 4)
                Button {
                    openSettings()
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 14, weight: .medium))
                }
                .buttonStyle(ShixuIconButtonStyle(inSidebar: true, size: 30))
                .help("设置（⌘,）")
                .accessibilityLabel("设置")
            }
            .padding(.horizontal, 13)
            .padding(.bottom, 13)
        }
    }

    @ViewBuilder
    private var reminderStatus: some View {
        if reminders.isUsable {
            HStack(spacing: 8) {
                Image(systemName: "bell.badge")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.shixuSidebarText)
                    .frame(width: 22, height: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(reminders.statusTitle)
                        .font(.shixuUI(size: 11.5, weight: .medium))
                        .foregroundStyle(Color.shixuSidebarText.opacity(0.9))
                    Text(reminders.statusDetail)
                        .font(.shixuUI(size: 10, weight: .regular))
                        .foregroundStyle(Color.shixuSidebarMuted)
                        .lineLimit(1)
                }
            }
            .accessibilityElement(children: .combine)
        } else {
            Button {
                Task { await handleReminderTap() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: reminders.isDenied ? "bell.slash" : "bell")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(reminders.isDenied ? Color.shixuSidebarSecondary : Color.shixuSidebarText)
                        .frame(width: 22, height: 28)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(reminders.statusTitle)
                            .font(.shixuUI(size: 11.5, weight: .medium))
                            .foregroundStyle(Color.shixuSidebarText.opacity(0.92))
                        Text(reminders.statusDetail)
                            .font(.shixuUI(size: 10, weight: .regular))
                            .foregroundStyle(Color.shixuSidebarMuted)
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.shixuSidebarText.opacity(reminders.isDenied ? 0 : 0.055))
                )
                .contentShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
            }
            .buttonStyle(.plain)
            .shixuPointingHand()
            .help(reminders.isDenied ? "打开系统通知设置" : "允许云中札记发送到期提醒")
            .accessibilityLabel("\(reminders.statusTitle)，\(reminders.statusDetail)")
        }
    }

    private func handleReminderTap() async {
        if reminders.isDenied {
            reminders.openSystemSettings()
        } else if !reminders.isDetermined {
            _ = await reminders.requestAuthorizationAndSync(tasks: store.tasks, now: now)
        }
    }

    private func select(_ scope: SidebarScope) {
        router.selection = scope
        router.searchText = ""
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.shixuUI(size: 11, weight: .semibold))
            .foregroundStyle(Color.shixuSidebarMuted)
            .tracking(0.4)
    }
}

private struct SidebarRowButton<Leading: View>: View {
    let title: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let leading: () -> Leading

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                leading()
                    .foregroundStyle(isSelected ? Color.shixuSidebarSelectionText : Color.shixuSidebarSecondary)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.shixuUI(size: 13, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? Color.shixuSidebarSelectionText : Color.shixuSidebarText.opacity(0.92))
                    .lineLimit(1)
                Spacer(minLength: 6)
                if count > 0 {
                    CountBadge(count: count, tone: isSelected ? .sidebarSelected : .sidebar)
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 35)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Color.shixuSidebarSelection : (isHovering ? Color.shixuSidebarHover : Color.clear))
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .shixuPointingHand()
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.13), value: isHovering)
        .animation(.easeOut(duration: 0.16), value: isSelected)
        .accessibilityLabel(count > 0 ? "\(title)，\(count) 项" : title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
