import SwiftUI
import ShixuCore

struct AddTaskSheet: View {
    let seed: ComposerSeed

    @Environment(\.dismiss) private var dismiss
    @Environment(TaskStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(ReminderCenter.self) private var reminders

    @State private var title: String
    @State private var notes = ""
    @State private var selectedListID: UUID?
    @State private var dueEnabled: Bool
    @State private var dueDate: Date
    @State private var dueHasTime: Bool
    @State private var reminderEnabled = false
    @State private var reminderDate: Date
    @State private var priority: TaskPriority = .none
    @FocusState private var isTitleFocused: Bool

    private let calendar = Calendar.current
    private var now: Date { .now }

    init(seed: ComposerSeed) {
        self.seed = seed
        _title = State(initialValue: seed.initialTitle)
        _selectedListID = State(initialValue: seed.listID)
        _dueEnabled = State(initialValue: seed.dueDate != nil)
        _dueDate = State(initialValue: seed.dueDate ?? Date.now.addingTimeInterval(3600))
        _dueHasTime = State(initialValue: seed.dueHasTime)
        _reminderDate = State(initialValue: (seed.dueDate ?? Date.now).addingTimeInterval(-600))
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var targetList: TaskList? {
        selectedListID.flatMap { store.list(id: $0) } ?? store.inbox
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 26)
                .padding(.top, 24)
                .padding(.bottom, 10)

            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 16) {
                    titleField
                    notesField
                    schedulePanel
                }
                .padding(.horizontal, 26)
                .padding(.top, 4)
                .padding(.bottom, 18)
            }
            .scrollIndicators(.automatic)

            footer
                .padding(.horizontal, 26)
                .padding(.top, 12)
                .padding(.bottom, 22)
        }
        .frame(width: 560)
        .frame(maxHeight: 720)
        .background(Color.shixuPaper)
        .onAppear {
            if selectedListID == nil || store.list(id: selectedListID ?? UUID()) == nil {
                selectedListID = store.inbox?.id
            }
            if seed.dueDate == nil {
                dueDate = defaultDueDate()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                isTitleFocused = true
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("新的一件事")
                    .font(.shixuUI(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.shixuInkSecondary)
                Text("新建任务")
                    .font(.shixuDisplay(size: 28))
                    .foregroundStyle(Color.shixuInk)
            }
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
            }
            .buttonStyle(ShixuIconButtonStyle(size: 28))
            .accessibilityLabel("关闭新建任务")
            .keyboardShortcut(.cancelAction)
        }
    }

    private var titleField: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("把想做的事写下来", text: $title, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.shixuDisplay(size: 22, weight: .semibold))
                .foregroundStyle(Color.shixuInk)
                .lineLimit(1...3)
                .focused($isTitleFocused)
                .onSubmit(createTask)
                .accessibilityLabel("任务标题")
            SubtleDivider()
        }
    }

    private var notesField: some View {
        VStack(alignment: .leading, spacing: 7) {
            fieldLabel("备注", systemImage: "text.alignleft")
            ZStack(alignment: .topLeading) {
                if notes.isEmpty {
                    Text("可选，写下一些细节…")
                        .font(.shixuUI(size: 13))
                        .foregroundStyle(Color.shixuInkTertiary)
                        .padding(.top, 8)
                        .padding(.leading, 6)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $notes)
                    .font(.shixuUI(size: 13))
                    .foregroundStyle(Color.shixuInk)
                    .scrollContentBackground(.hidden)
                    .scrollIndicators(.never)
                    .background(Color.clear)
                    .frame(height: 64)
                    .accessibilityLabel("任务备注")
            }
            .padding(7)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.shixuSurface.opacity(0.62))
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .stroke(Color.shixuHairline, lineWidth: 1)
                    )
            )
        }
    }

    private var schedulePanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                fieldLabel("清单", systemImage: "tray")
                Spacer()
                Menu {
                    ForEach(store.lists) { list in
                        Button {
                            selectedListID = list.id
                        } label: {
                            Label(list.name, systemImage: targetList?.id == list.id ? "checkmark" : "circle")
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        ListDot(color: targetList?.color.color ?? Color.shixuInkTertiary, size: 9)
                        Text(targetList?.name ?? "收集箱")
                            .font(.shixuUI(size: 12.5, weight: .medium))
                            .foregroundStyle(Color.shixuInk)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(Color.shixuInkTertiary)
                    }
                    .padding(.horizontal, 9)
                    .frame(height: 29)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.shixuPaperRaised)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .stroke(Color.shixuHairline, lineWidth: 1)
                            )
                    )
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .shixuPointingHand()
            }
            .padding(.vertical, 13)

            SubtleDivider()

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    fieldLabel("到期", systemImage: "calendar")
                    Spacer()
                    Toggle("", isOn: $dueEnabled)
                        .labelsHidden()
                        .toggleStyle(ShixuSwitchToggleStyle())
                        .accessibilityLabel("设置到期时间")
                        .onChange(of: dueEnabled) { _, isOn in
                            if isOn {
                                dueDate = defaultDueDate()
                                dueHasTime = false
                            }
                        }
                }
                if dueEnabled {
                    HStack(spacing: 8) {
                        DatePicker("到期日期", selection: $dueDate, displayedComponents: .date)
                            .labelsHidden()
                            .datePickerStyle(.field)
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                            .shixuPointingHand()
                        Spacer(minLength: 4)
                        HStack(spacing: 5) {
                            Text("指定时间")
                                .font(.shixuUI(size: 11.5, weight: .medium))
                                .foregroundStyle(Color.shixuInkSecondary)
                            Toggle("指定时间", isOn: $dueHasTime)
                                .labelsHidden()
                                .toggleStyle(ShixuSwitchToggleStyle())
                                .accessibilityLabel("指定到期时间")
                                .onChange(of: dueHasTime) { _, isOn in
                                    if isOn {
                                        dueDate = timedDate(from: dueDate)
                                    } else {
                                        dueDate = calendar.startOfDay(for: dueDate)
                                    }
                                }
                        }
                    }
                    if dueHasTime {
                        DatePicker("到期时间", selection: $dueDate, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                            .datePickerStyle(.field)
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                            .shixuPointingHand()
                    }
                }
            }
            .padding(.vertical, 13)

            SubtleDivider()

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    fieldLabel("提醒", systemImage: "bell")
                    Spacer()
                    Toggle("", isOn: $reminderEnabled)
                        .labelsHidden()
                        .toggleStyle(ShixuSwitchToggleStyle())
                        .accessibilityLabel("设置时间提醒")
                        .onChange(of: reminderEnabled) { _, isOn in
                            if isOn {
                                reminderDate = defaultReminderDate()
                                if !reminders.isDetermined && !reminders.isRequesting {
                                    Task { _ = await reminders.requestAuthorization() }
                                }
                            }
                        }
                }
                if reminderEnabled {
                    DatePicker(
                        "提醒时间",
                        selection: $reminderDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .labelsHidden()
                    .datePickerStyle(.field)
                    .environment(\.locale, Locale(identifier: "zh_CN"))
                    .shixuPointingHand()

                    if reminders.isDenied {
                        HStack(spacing: 6) {
                            Image(systemName: "bell.slash")
                            Text("系统通知已关闭，稍后可在设置中开启。")
                            Spacer(minLength: 4)
                            Button("去开启") { reminders.openSystemSettings() }
                                .font(.shixuUI(size: 11, weight: .semibold))
                                .foregroundStyle(Color.shixuBrand)
                                .buttonStyle(.plain)
                                .shixuPointingHand()
                        }
                        .font(.shixuUI(size: 11))
                        .foregroundStyle(Color.shixuInkSecondary)
                    }
                }
            }
            .padding(.vertical, 13)

            SubtleDivider()

            VStack(alignment: .leading, spacing: 9) {
                fieldLabel("优先级", systemImage: "flag")
                Picker("优先级", selection: priorityBinding) {
                    ForEach(TaskPriority.allCases) { priority in
                        Text(priority.label).tag(priority)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .shixuPointingHand()
                .accessibilityLabel("任务优先级")
            }
            .padding(.vertical, 13)
        }
        .padding(.horizontal, 13)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.shixuSurface.opacity(0.42))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.shixuHairline, lineWidth: 1)
                )
        )
    }

    private func fieldLabel(_ title: String, systemImage: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: systemImage)
                .font(.system(size: 11.5, weight: .medium))
                .frame(width: 15)
            Text(title)
                .font(.shixuUI(size: 12, weight: .semibold))
        }
        .foregroundStyle(Color.shixuInkSecondary)
    }

    private var priorityBinding: Binding<TaskPriority> {
        Binding(get: { priority }, set: { priority = $0 })
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Text(dueEnabled ? dueSummary : "不设到期日，想起来再做。")
                .font(.shixuUI(size: 11))
                .foregroundStyle(Color.shixuInkTertiary)
                .lineLimit(1)
            Spacer()
            Button("取消") {
                dismiss()
            }
            .buttonStyle(ShixuQuietButtonStyle())
            .keyboardShortcut(.cancelAction)

            Button("添加任务") {
                createTask()
            }
            .buttonStyle(ShixuPrimaryButtonStyle())
            .disabled(trimmedTitle.isEmpty)
            .keyboardShortcut(.defaultAction)
            .accessibilityHint("创建任务并打开详情")
        }
    }

    private var dueSummary: String {
        let day = TaskDateText.dueLabel(for: dueDate, hasTime: dueHasTime, relativeTo: now, calendar: calendar)
        return "到期：\(day)"
    }

    private func defaultDueDate() -> Date {
        let today = calendar.startOfDay(for: now)
        if calendar.component(.hour, from: now) < 22 {
            return today
        }
        return calendar.date(byAdding: .day, value: 1, to: today) ?? today
    }

    private func defaultReminderDate() -> Date {
        if dueEnabled {
            if dueHasTime {
                let candidate = dueDate.addingTimeInterval(-10 * 60)
                if candidate > now.addingTimeInterval(45) { return candidate }
                if dueDate > now.addingTimeInterval(45) { return dueDate }
            } else {
                let nine = TaskDateText.date(onDayOf: dueDate, hour: 9, calendar: calendar)
                if nine > now.addingTimeInterval(45) { return nine }
            }
        }
        let nextHour = calendar.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
        return calendar.date(bySetting: .minute, value: 0, of: nextHour) ?? nextHour
    }

    private func timedDate(from date: Date) -> Date {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        if (parts.hour ?? 0) == 0 && (parts.minute ?? 0) == 0 {
            if calendar.isDate(date, inSameDayAs: now) {
                let nextHour = calendar.date(byAdding: .hour, value: 1, to: now) ?? now
                if calendar.isDate(nextHour, inSameDayAs: now) {
                    return calendar.date(bySetting: .minute, value: 0, of: nextHour) ?? nextHour
                }
                return calendar.date(bySettingHour: 23, minute: 30, second: 0, of: now) ?? now
            }
            return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: date) ?? date
        }
        return date
    }

    private func createTask() {
        guard !trimmedTitle.isEmpty else { return }
        let created = store.createRootTask(
            title: trimmedTitle,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            listID: targetList?.id,
            dueDate: dueEnabled ? dueDate : nil,
            dueHasTime: dueEnabled && dueHasTime,
            reminderDate: reminderEnabled ? reminderDate : nil,
            priority: priority,
            now: now
        )
        guard let created else { return }
        if case .smart(.completed) = router.selection {
            router.selection = .smart(.all)
        }
        router.searchText = ""
        router.openTask(created.id)
        dismiss()
        if reminderEnabled && !reminders.isUsable {
            Task {
                _ = await reminders.requestAuthorizationAndSync(tasks: store.tasks, now: now)
            }
        }
    }
}
