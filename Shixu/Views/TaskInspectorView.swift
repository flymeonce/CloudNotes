import SwiftUI
import ShixuCore

struct TaskInspectorView: View {
    let taskID: UUID

    @Environment(TaskStore.self) private var store

    var body: some View {
        if let task = store.task(id: taskID) {
            TaskInspectorContent(task: task)
                .id(task.id)
        } else {
            Color.shixuPaperRaised
        }
    }
}

private struct TaskInspectorContent: View {
    @Bindable var task: TaskItem

    @Environment(TaskStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(ReminderCenter.self) private var reminders

    @State private var newSubtaskTitle = ""
    @FocusState private var isSubtaskFieldFocused: Bool

    private let calendar = Calendar.current
    private var now: Date { .now }

    private var listColor: Color {
        task.list?.color.color ?? .shixuBrand
    }

    private var isOverdue: Bool {
        TaskDateText.isOverdue(task, now: now, calendar: calendar)
    }

    var body: some View {
        VStack(spacing: 0) {
            inspectorHeader
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 4)

            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 18) {
                    titleBlock
                    notesBlock
                    propertyBlocks
                    subtaskBlock
                    metaFooter
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .scrollIndicators(.automatic)
        }
        .background(Color.shixuPaperRaised.ignoresSafeArea())
    }

    // MARK: Header

    private var inspectorHeader: some View {
        HStack(spacing: 8) {
            if let parent = task.parent {
                Button {
                    router.openTask(parent.id)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text("上级任务")
                    }
                    .font(.shixuUI(size: 11.5, weight: .medium))
                    .foregroundStyle(Color.shixuInkSecondary)
                    .padding(.horizontal, 8)
                    .frame(height: 26)
                    .background(Capsule().fill(Color.shixuSurface))
                }
                .buttonStyle(.plain)
                .shixuPointingHand()
                .help("回到上级任务")
            } else {
                Text("任务详情")
                    .font(.shixuUI(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.shixuInkSecondary)
            }
            Spacer()
            Button {
                router.closeInspector()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .semibold))
            }
            .buttonStyle(ShixuIconButtonStyle(size: 28))
            .accessibilityLabel("关闭任务详情")
            .keyboardShortcut(.escape, modifiers: [])
        }
    }

    // MARK: Writing

    private var titleBlock: some View {
        HStack(alignment: .top, spacing: 11) {
            ShixuCheckButton(
                isOn: task.isCompleted,
                tint: listColor,
                size: 25,
                accessibilityLabel: task.isCompleted ? "重新打开任务" : "完成任务"
            ) {
                withAnimation(.snappy(duration: 0.24)) {
                    store.toggleCompletion(task, now: now)
                }
            }
            .padding(.top, 3)

            TextField("任务标题", text: $task.title, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.shixuDisplay(size: 22, weight: .semibold))
                .foregroundStyle(task.isCompleted ? Color.shixuInkSecondary : Color.shixuInk)
                .strikethrough(task.isCompleted, color: Color.shixuInkTertiary)
                .lineLimit(1...4)
                .onChange(of: task.title) { _, _ in store.noteEditing() }
                .accessibilityLabel("任务标题")
        }
        .padding(.top, 2)
    }

    private var notesBlock: some View {
        VStack(alignment: .leading, spacing: 7) {
            blockLabel("备注", systemImage: "text.alignleft")
            ZStack(alignment: .topLeading) {
                if task.notes.isEmpty {
                    Text("写下一些细节…")
                        .font(.shixuUI(size: 13))
                        .foregroundStyle(Color.shixuInkTertiary)
                        .padding(.top, 8)
                        .padding(.leading, 6)
                        .allowsHitTesting(false)
                }
                TextEditor(text: $task.notes)
                    .font(.shixuUI(size: 13))
                    .foregroundStyle(Color.shixuInk)
                    .lineSpacing(2)
                    .scrollContentBackground(.hidden)
                    .scrollIndicators(.never)
                    .background(Color.clear)
                    .frame(minHeight: 72, maxHeight: 130)
                    .fixedSize(horizontal: false, vertical: false)
                    .onChange(of: task.notes) { _, _ in store.noteEditing() }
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

    private var propertyBlocks: some View {
        VStack(alignment: .leading, spacing: 0) {
            listBlock
                .padding(.vertical, 13)
            SubtleDivider()
            dueBlock
                .padding(.vertical, 13)
            SubtleDivider()
            reminderBlock
                .padding(.vertical, 13)
            SubtleDivider()
            priorityBlock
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

    private func blockLabel(_ title: String, systemImage: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: systemImage)
                .font(.system(size: 11.5, weight: .medium))
                .frame(width: 15)
            Text(title)
                .font(.shixuUI(size: 12, weight: .semibold))
        }
        .foregroundStyle(Color.shixuInkSecondary)
    }

    // MARK: List

    private var listBlock: some View {
        HStack(spacing: 8) {
            blockLabel("清单", systemImage: "tray")
            Spacer(minLength: 10)
            Menu {
                ForEach(store.lists) { list in
                    Button {
                        store.move(task, to: list)
                    } label: {
                        Label(list.name, systemImage: task.list?.id == list.id ? "checkmark" : "circle")
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    ListDot(color: task.list?.color.color ?? Color.shixuInkTertiary, size: 9)
                    Text(task.list?.name ?? "未分类")
                        .font(.shixuUI(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.shixuInk)
                        .lineLimit(1)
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
            .accessibilityLabel("所属清单：\(task.list?.name ?? "未分类")")
        }
    }

    // MARK: Due date

    private var dueBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                blockLabel("到期", systemImage: "calendar")
                if isOverdue {
                    Text("已逾期")
                        .font(.shixuUI(size: 10.5, weight: .semibold))
                        .foregroundStyle(Color.shixuDanger)
                        .padding(.horizontal, 6)
                        .frame(height: 19)
                        .background(Capsule().fill(Color.shixuDangerSoft))
                }
                Spacer()
                Toggle("", isOn: dueEnabledBinding)
                    .labelsHidden()
                    .toggleStyle(ShixuSwitchToggleStyle())
                    .accessibilityLabel("设置到期时间")
            }

            if task.dueDate != nil {
                VStack(alignment: .leading, spacing: 9) {
                    HStack(spacing: 8) {
                        DatePicker(
                            "到期日期",
                            selection: dueDateBinding,
                            displayedComponents: .date
                        )
                        .labelsHidden()
                        .datePickerStyle(.field)
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                        .shixuPointingHand()
                        Spacer(minLength: 4)
                        HStack(spacing: 5) {
                            Text("指定时间")
                                .font(.shixuUI(size: 11.5, weight: .medium))
                                .foregroundStyle(Color.shixuInkSecondary)
                            Toggle("指定时间", isOn: dueHasTimeBinding)
                                .labelsHidden()
                                .toggleStyle(ShixuSwitchToggleStyle())
                                .accessibilityLabel("指定到期时间")
                        }
                    }
                    if task.dueHasTime {
                        DatePicker(
                            "到期时间",
                            selection: dueTimeBinding,
                            displayedComponents: .hourAndMinute
                        )
                        .labelsHidden()
                        .datePickerStyle(.field)
                        .environment(\.locale, Locale(identifier: "zh_CN"))
                        .shixuPointingHand()
                    }
                    ShixuFlowLayout(spacing: 6) {
                        ForEach(quickDueChoices, id: \.title) { choice in
                            Button(choice.title) {
                                applyQuickDue(choice.date)
                            }
                            .buttonStyle(ShixuChipButtonStyle(isSelected: calendar.isDate(task.dueDate ?? now, inSameDayAs: choice.date)))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var quickDueChoices: [(title: String, date: Date)] {
        let today = calendar.startOfDay(for: now)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) ?? today
        let weekday = calendar.component(.weekday, from: now)
        var daysUntilMonday = (2 - weekday + 7) % 7
        if daysUntilMonday == 0 { daysUntilMonday = 7 }
        let nextMonday = calendar.date(byAdding: .day, value: daysUntilMonday, to: today) ?? today
        return [("今天", today), ("明天", tomorrow), ("下周一", nextMonday)]
    }

    private var dueEnabledBinding: Binding<Bool> {
        Binding(
            get: { task.dueDate != nil },
            set: { enabled in
                if enabled {
                    let day = calendar.component(.hour, from: now) < 23
                        ? calendar.startOfDay(for: now)
                        : (calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now)
                    store.setDueDate(task, date: day, hasTime: false)
                } else {
                    store.setDueDate(task, date: nil, hasTime: false)
                }
            }
        )
    }

    private var dueDateBinding: Binding<Date> {
        Binding(
            get: { task.dueDate ?? now },
            set: { newValue in
                let merged = mergeDay(newValue, withTimeFrom: task.dueDate)
                store.setDueDate(task, date: merged, hasTime: task.dueHasTime)
            }
        )
    }

    private var dueHasTimeBinding: Binding<Bool> {
        Binding(
            get: { task.dueHasTime },
            set: { enabled in
                guard let due = task.dueDate else { return }
                if enabled {
                    let parts = calendar.dateComponents([.hour, .minute], from: due)
                    let target: Date
                    if (parts.hour ?? 0) == 0 && (parts.minute ?? 0) == 0 {
                        target = suggestedTime(on: due)
                    } else {
                        target = due
                    }
                    store.setDueDate(task, date: target, hasTime: true)
                } else {
                    store.setDueDate(task, date: calendar.startOfDay(for: due), hasTime: false)
                }
            }
        )
    }

    private var dueTimeBinding: Binding<Date> {
        Binding(
            get: { task.dueDate ?? now },
            set: { newValue in
                guard let due = task.dueDate else { return }
                let day = calendar.dateComponents([.year, .month, .day], from: due)
                let time = calendar.dateComponents([.hour, .minute], from: newValue)
                var parts = day
                parts.hour = time.hour
                parts.minute = time.minute
                parts.second = 0
                store.setDueDate(task, date: calendar.date(from: parts) ?? newValue, hasTime: true)
            }
        )
    }

    private func mergeDay(_ newDay: Date, withTimeFrom old: Date?) -> Date {
        let dayParts = calendar.dateComponents([.year, .month, .day], from: newDay)
        if task.dueHasTime, let old {
            let timeParts = calendar.dateComponents([.hour, .minute], from: old)
            var combined = dayParts
            combined.hour = timeParts.hour
            combined.minute = timeParts.minute
            combined.second = 0
            return calendar.date(from: combined) ?? newDay
        }
        return calendar.startOfDay(for: newDay)
    }

    private func suggestedTime(on day: Date) -> Date {
        if calendar.isDate(day, inSameDayAs: now) {
            let nextHour = calendar.date(byAdding: .hour, value: 1, to: now) ?? now
            if calendar.isDate(nextHour, inSameDayAs: now) {
                return calendar.date(bySetting: .minute, value: 0, of: nextHour) ?? nextHour
            }
            return calendar.date(bySettingHour: 23, minute: 30, second: 0, of: now) ?? now
        }
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
    }

    private func applyQuickDue(_ day: Date) {
        let merged = mergeDay(day, withTimeFrom: task.dueDate)
        store.setDueDate(task, date: merged, hasTime: task.dueHasTime)
    }

    // MARK: Reminder

    private var reminderBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                blockLabel("提醒", systemImage: "bell")
                Spacer()
                Toggle("", isOn: reminderEnabledBinding)
                    .labelsHidden()
                    .toggleStyle(ShixuSwitchToggleStyle())
                    .accessibilityLabel("设置时间提醒")
            }

            if task.reminderDate != nil {
                VStack(alignment: .leading, spacing: 9) {
                    DatePicker(
                        "提醒时间",
                        selection: reminderDateBinding,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .labelsHidden()
                    .datePickerStyle(.field)
                    .environment(\.locale, Locale(identifier: "zh_CN"))
                    .shixuPointingHand()

                    ShixuFlowLayout(spacing: 6) {
                        ForEach(Array(reminderQuickOptions.enumerated()), id: \.offset) { _, option in
                            Button(option.title) {
                                applyReminder(option.date)
                            }
                            .buttonStyle(ShixuChipButtonStyle(isSelected: isReminderOptionSelected(option.date)))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if let reminder = task.reminderDate, reminder <= now {
                        reminderNote(
                            icon: "clock.badge.exclamationmark",
                            text: "这个提醒时间已经过去，改到未来才会生效。",
                            tint: .shixuWarning
                        )
                    } else if reminders.isDenied {
                        reminderPermissionNote
                    } else if reminders.isRequesting {
                        reminderNote(
                            icon: "hourglass",
                            text: "正在请求通知权限…",
                            tint: .shixuInkSecondary
                        )
                    } else if !reminders.isDetermined {
                        reminderPermissionNote
                    }
                }
            }
        }
    }

    private var reminderPermissionNote: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "bell.slash")
                .font(.system(size: 10.5, weight: .medium))
                .padding(.top, 2)
            Text(reminders.isDenied ? "系统通知已关闭，这个提醒暂时不会送出。" : "允许云中札记发送通知，提醒才会准时出现。")
                .font(.shixuUI(size: 11))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button(reminders.isDenied ? "去开启" : "允许") {
                if reminders.isDenied {
                    reminders.openSystemSettings()
                } else {
                    Task {
                        _ = await reminders.requestAuthorizationAndSync(tasks: store.tasks, now: now)
                    }
                }
            }
            .font(.shixuUI(size: 11, weight: .semibold))
            .foregroundStyle(Color.shixuBrand)
            .buttonStyle(.plain)
            .shixuPointingHand()
        }
        .foregroundStyle(Color.shixuInkSecondary)
    }

    private func reminderNote(icon: String, text: String, tint: Color) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10.5, weight: .medium))
                .padding(.top, 2)
            Text(text)
                .font(.shixuUI(size: 11))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(tint)
    }

    private var reminderEnabledBinding: Binding<Bool> {
        Binding(
            get: { task.reminderDate != nil },
            set: { enabled in
                if enabled {
                    applyReminder(defaultReminderDate())
                } else {
                    store.setReminderDate(task, date: nil)
                }
            }
        )
    }

    private var reminderDateBinding: Binding<Date> {
        Binding(
            get: { task.reminderDate ?? defaultReminderDate() },
            set: { newValue in
                store.setReminderDate(task, date: newValue)
            }
        )
    }

    private struct ReminderOption {
        let title: String
        let date: Date
    }

    private var reminderQuickOptions: [ReminderOption] {
        var options: [ReminderOption] = []
        if let due = task.dueDate {
            let effectiveDue: Date
            if task.dueHasTime {
                effectiveDue = due
            } else {
                effectiveDue = TaskDateText.date(onDayOf: due, hour: 9, calendar: calendar)
            }
            options.append(ReminderOption(
                title: task.dueHasTime ? "到期时" : "到期日 09:00",
                date: effectiveDue
            ))
            options.append(ReminderOption(title: "提前 10 分钟", date: effectiveDue.addingTimeInterval(-10 * 60)))
            options.append(ReminderOption(title: "提前 1 小时", date: effectiveDue.addingTimeInterval(-60 * 60)))
        }
        options.append(ReminderOption(title: "1 小时后", date: now.addingTimeInterval(60 * 60)))
        let evening = calendar.date(bySettingHour: 20, minute: 0, second: 0, of: now) ?? now
        if evening > now.addingTimeInterval(30 * 60) {
            options.append(ReminderOption(title: "今晚 20:00", date: evening))
        }
        let tomorrowMorning = TaskDateText.date(
            onDayOf: calendar.date(byAdding: .day, value: 1, to: now) ?? now,
            hour: 9,
            calendar: calendar
        )
        options.append(ReminderOption(title: "明早 09:00", date: tomorrowMorning))

        var seen: Set<Int> = []
        return options.filter { option in
            guard option.date > now.addingTimeInterval(30) else { return false }
            let minuteStamp = Int(option.date.timeIntervalSinceReferenceDate / 60)
            return seen.insert(minuteStamp).inserted
        }
    }

    private func isReminderOptionSelected(_ date: Date) -> Bool {
        guard let reminder = task.reminderDate else { return false }
        return calendar.isDate(reminder, equalTo: date, toGranularity: .minute)
    }

    private func defaultReminderDate() -> Date {
        if let due = task.dueDate {
            if task.dueHasTime {
                let suggested = due.addingTimeInterval(-10 * 60)
                if suggested > now.addingTimeInterval(45) { return suggested }
                if due > now.addingTimeInterval(45) { return due }
            } else {
                let nine = TaskDateText.date(onDayOf: due, hour: 9, calendar: calendar)
                if nine > now.addingTimeInterval(45) { return nine }
            }
        }
        let nextHour = calendar.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
        return calendar.date(bySetting: .minute, value: 0, of: nextHour) ?? nextHour
    }

    private func applyReminder(_ date: Date) {
        store.setReminderDate(task, date: date)
        if !reminders.isDetermined && !reminders.isRequesting {
            Task {
                _ = await reminders.requestAuthorizationAndSync(tasks: store.tasks, now: now)
            }
        }
    }

    // MARK: Priority

    private var priorityBlock: some View {
        VStack(alignment: .leading, spacing: 9) {
            blockLabel("优先级", systemImage: "flag")
            Picker("优先级", selection: priorityBinding) {
                ForEach(TaskPriority.allCases) { priority in
                    Text(priority.label).tag(priority.rawValue)
                }
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .shixuPointingHand()
            .accessibilityLabel("任务优先级")
        }
    }

    private var priorityBinding: Binding<Int> {
        Binding(
            get: { task.priorityRaw },
            set: { newValue in
                store.setPriority(task, TaskPriority(rawValue: newValue) ?? .none)
            }
        )
    }

    // MARK: Subtasks

    private var subtaskBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                blockLabel("子任务", systemImage: "checklist")
                Spacer()
                let counts = task.subtaskCounts
                if counts.total > 0 {
                    Text("\(counts.completed) / \(counts.total)")
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.shixuInkSecondary)
                }
            }

            if task.subtasks.isEmpty {
                Text("把一件事拆成几个小步骤，会更容易开始。")
                    .font(.shixuUI(size: 11.5))
                    .foregroundStyle(Color.shixuInkTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 2) {
                    ForEach(task.sortedSubtasks) { subtask in
                        InspectorSubtaskRow(subtask: subtask)
                    }
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(isSubtaskFieldFocused ? Color.shixuBrand : Color.shixuInkTertiary)
                    .frame(width: 17)
                TextField("添加子任务，按回车保存", text: $newSubtaskTitle)
                    .textFieldStyle(.plain)
                    .font(.shixuUI(size: 12.5))
                    .focused($isSubtaskFieldFocused)
                    .onSubmit(addSubtask)
                if !newSubtaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button("添加") {
                        addSubtask()
                    }
                    .font(.shixuUI(size: 11, weight: .semibold))
                    .foregroundStyle(Color.shixuBrand)
                    .buttonStyle(.plain)
                    .shixuPointingHand()
                }
            }
            .padding(.horizontal, 9)
            .frame(height: 34)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(Color.shixuPaperRaised)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(isSubtaskFieldFocused ? Color.shixuBrand : Color.shixuHairline, lineWidth: isSubtaskFieldFocused ? 1.4 : 1)
                    )
            )
            .animation(.easeOut(duration: 0.14), value: isSubtaskFieldFocused)
        }
    }

    private func addSubtask() {
        let title = newSubtaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        withAnimation(.snappy(duration: 0.22)) {
            _ = store.createSubtask(in: task, title: title, now: now)
            newSubtaskTitle = ""
        }
        isSubtaskFieldFocused = true
    }

    // MARK: Footer

    private var metaFooter: some View {
        VStack(alignment: .leading, spacing: 12) {
            SubtleDivider()
            VStack(alignment: .leading, spacing: 3) {
                Text("创建于 \(TaskDateText.dayLabel(for: task.createdAt, relativeTo: now, calendar: calendar)) \(TaskDateText.clock(task.createdAt, calendar: calendar))")
                if let completedAt = task.completedAt {
                    Text("完成于 \(TaskDateText.dayLabel(for: completedAt, relativeTo: now, calendar: calendar)) \(TaskDateText.clock(completedAt, calendar: calendar))")
                }
            }
            .font(.shixuUI(size: 10.5))
            .foregroundStyle(Color.shixuInkTertiary)

            Button {
                router.requestDeletion(of: task)
            } label: {
                Label("删除任务", systemImage: "trash")
                    .font(.shixuUI(size: 12, weight: .medium))
                    .foregroundStyle(Color.shixuDanger.opacity(0.9))
                    .padding(.horizontal, 9)
                    .frame(height: 29)
            }
            .buttonStyle(.plain)
            .shixuPointingHand()
            .accessibilityLabel("删除任务")
        }
    }
}

private struct InspectorSubtaskRow: View {
    @Bindable var subtask: TaskItem

    @Environment(TaskStore.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var isHovering = false

    private var listColor: Color {
        subtask.list?.color.color ?? .shixuBrand
    }

    private var descendantCount: (total: Int, completed: Int) {
        subtask.subtaskCounts
    }

    var body: some View {
        HStack(spacing: 8) {
            ShixuCheckButton(
                isOn: subtask.isCompleted,
                tint: listColor,
                size: 18,
                accessibilityLabel: subtask.isCompleted ? "重新打开子任务" : "完成子任务"
            ) {
                withAnimation(.snappy(duration: 0.22)) {
                    store.toggleCompletion(subtask, now: .now)
                }
            }

            TextField("子任务", text: $subtask.title)
                .textFieldStyle(.plain)
                .font(.shixuUI(size: 12.5, weight: .regular))
                .foregroundStyle(subtask.isCompleted ? Color.shixuInkTertiary : Color.shixuInk.opacity(0.92))
                .strikethrough(subtask.isCompleted, color: Color.shixuInkTertiary)
                .onChange(of: subtask.title) { _, _ in store.noteEditing() }
                .accessibilityLabel("子任务标题")

            if descendantCount.total > 0 {
                Text("\(descendantCount.completed)/\(descendantCount.total)")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.shixuInkTertiary)
                    .help("包含下一级子任务")
            }

            Button {
                router.openTask(subtask.id)
            } label: {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(Color.shixuInkTertiary)
                    .frame(width: 22, height: 24)
            }
            .buttonStyle(.plain)
            .shixuPointingHand()
            .help("打开子任务")
            .accessibilityLabel("打开子任务 \(subtask.title)")

            if isHovering {
                Button {
                    withAnimation(.snappy(duration: 0.22)) {
                        store.delete(subtask)
                    }
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.shixuInkTertiary)
                        .frame(width: 22, height: 24)
                }
                .buttonStyle(.plain)
                .shixuPointingHand()
                .help("删除子任务")
                .accessibilityLabel("删除子任务")
                .transition(.opacity)
            }
        }
        .padding(.vertical, 3)
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovering)
    }
}
