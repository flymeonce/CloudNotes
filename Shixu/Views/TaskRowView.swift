import SwiftUI
import ShixuCore

struct TaskRowView: View {
    let task: TaskItem
    let now: Date
    let isSelected: Bool
    let onOpen: () -> Void
    let onRequestDelete: () -> Void

    @Environment(TaskStore.self) private var store
    @State private var isHovering = false

    private var listColor: Color {
        task.list?.color.color ?? .shixuBrand
    }

    private var isOverdue: Bool {
        TaskDateText.isOverdue(task, now: now)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ShixuCheckButton(
                isOn: task.isCompleted,
                tint: listColor,
                size: 21,
                accessibilityLabel: task.isCompleted ? "重新打开「\(task.title)」" : "完成「\(task.title)」"
            ) {
                withAnimation(.snappy(duration: 0.24)) {
                    store.toggleCompletion(task, now: now)
                }
            }
            .padding(.top, 2)

            Button(action: onOpen) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 5) {
                        titleLine
                        metadataLine
                    }
                    Spacer(minLength: 6)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color.shixuInkTertiary)
                        .opacity(isHovering || isSelected ? 1 : 0)
                        .offset(x: isHovering || isSelected ? 0 : -3)
                }
                .contentShape(Rectangle())
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .shixuPointingHand()
            .accessibilityLabel("\(task.title)，\(task.isCompleted ? "已完成" : "未完成")")
            .accessibilityHint("打开任务详情")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(rowBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(isSelected ? Color.shixuBrand.opacity(0.24) : Color.clear, lineWidth: 1)
                )
        )
        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onHover { isHovering = $0 }
        .animation(.easeOut(duration: 0.13), value: isHovering)
        .animation(.easeOut(duration: 0.16), value: isSelected)
        .contextMenu {
            Button(task.isCompleted ? "重新打开任务" : "标记为完成") {
                withAnimation(.snappy(duration: 0.24)) {
                    store.toggleCompletion(task, now: now)
                }
            }
            Button("打开详情") { onOpen() }
            Divider()
            Menu("移至清单") {
                ForEach(store.lists) { list in
                    Button {
                        store.move(task, to: list)
                    } label: {
                        Label(
                            list.name,
                            systemImage: task.list?.id == list.id ? "checkmark" : (list.isInbox ? "tray" : "circle")
                        )
                    }
                    .disabled(task.list?.id == list.id)
                }
            }
            Divider()
            Button("删除任务…", role: .destructive) { onRequestDelete() }
        }
    }

    private var rowBackground: Color {
        if isSelected { return .shixuRowSelected }
        if isHovering { return .shixuRowHover }
        return .clear
    }

    @ViewBuilder
    private var titleLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if task.priority == .high {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.shixuInkSecondary)
                    .accessibilityLabel("高优先级")
            }
            Text(task.title)
                .font(.shixuUI(size: 14, weight: .medium))
                .foregroundStyle(task.isCompleted ? Color.shixuInkTertiary : Color.shixuInk)
                .strikethrough(task.isCompleted, color: Color.shixuInkTertiary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            if !task.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Image(systemName: "text.alignleft")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(Color.shixuInkTertiary)
                    .accessibilityLabel("有备注")
            }
        }
    }

    private var metadataLine: some View {
        HStack(spacing: 11) {
            if let list = task.list {
                HStack(spacing: 5) {
                    ListDot(color: list.color.color, size: 7)
                    Text(list.name)
                }
            }
            if let due = task.dueDate {
                HStack(spacing: 4) {
                    Image(systemName: isOverdue ? "clock.badge.exclamationmark" : "calendar")
                        .font(.system(size: 9.5, weight: .medium))
                    Text(TaskDateText.dueLabel(for: due, hasTime: task.dueHasTime, relativeTo: now))
                }
                .foregroundStyle(isOverdue ? Color.shixuDanger : Color.shixuInkSecondary)
            }
            if task.reminderDate != nil {
                TinyBell()
                    .foregroundStyle(Color.shixuInkSecondary)
            }
            if task.hasSubtasks {
                HStack(spacing: 3) {
                    Image(systemName: "checklist")
                        .font(.system(size: 9.5, weight: .medium))
                    Text("\(task.completedSubtaskCount)/\(task.subtaskCounts.total)")
                        .monospacedDigit()
                }
            }
            if task.priority != .none && task.priority != .high {
                HStack(spacing: 3) {
                    Image(systemName: "flag")
                        .font(.system(size: 9, weight: .medium))
                    Text(task.priority.label)
                }
                .foregroundStyle(task.priority.color)
            }
        }
        .font(.shixuUI(size: 11, weight: .medium))
        .foregroundStyle(Color.shixuInkSecondary.opacity(0.94))
        .lineLimit(1)
        .opacity(task.isCompleted ? 0.64 : 1)
    }
}
