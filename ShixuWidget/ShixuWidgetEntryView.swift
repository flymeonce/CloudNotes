import AppIntents
import ShixuCore
import SwiftUI
import WidgetKit

struct ShixuWidgetEntryView: View {
    let entry: ShixuEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                SmallTodayWidgetView(entry: entry)
            case .systemMedium:
                MediumTodayWidgetView(entry: entry)
            case .systemLarge:
                LargeTodayWidgetView(entry: entry)
            case .systemExtraLarge:
                ExtraLargeTodayWidgetView(entry: entry)
            @unknown default:
                LargeTodayWidgetView(entry: entry)
            }
        }
        .widgetURL(ShixuDeepLink.url(for: entry.digest.primaryRoute))
        .containerBackground(for: .widget) {
            ShixuWidgetBackdrop()
        }
    }
}

// MARK: - Shared

private struct ShixuWidgetBackdrop: View {
    var body: some View {
        // Flat #050505 in dark mode (as requested) and the app's warm paper
        // tone in light mode. The adaptive Color resolves automatically.
        Color.shixuWidgetBackground
    }
}

private struct WidgetCheckButton: View {
    let task: TaskSnapshot
    var size: CGFloat = 19

    var body: some View {
        Button(intent: ToggleTaskCompletionIntent(taskID: task.id.uuidString)) {
            ZStack {
                Circle()
                    .fill(task.isCompleted ? task.listColor.color : Color.clear)
                Circle()
                    // Use the list's own colour at full strength for both states.
                    // This replaces the faint 38% cream outline that made the rings
                    // hard to notice against the dark widget.
                    .strokeBorder(task.listColor.color, lineWidth: task.isCompleted ? 1.3 : 1.5)
                if task.isCompleted {
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.45, weight: .bold))
                        .foregroundStyle(Color.shixuWidgetInverseText)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: size, height: size)
            .frame(width: 26, height: 26)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(task.isCompleted ? "重新打开 \(task.title)" : "完成 \(task.title)")
        .accessibilityValue(task.isCompleted ? "已完成" : "未完成")
    }
}

private struct WidgetProgressBar: View {
    let progress: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.shixuWidgetHairline)
                Capsule()
                    .fill(Color.shixuWidgetInk)
                    .frame(width: max(progress > 0 ? 5 : 0, geometry.size.width * progress))
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}

private struct WidgetProgressRing: View {
    let done: Int
    let total: Int

    private var progress: Double {
        guard total > 0 else { return 0 }
        return min(1, max(0, Double(done) / Double(total)))
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.shixuWidgetHairline, lineWidth: 4.5)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Color.shixuWidgetInk, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(done)/\(total)")
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Color.shixuWidgetText)
        }
        .frame(width: 53, height: 53)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("今天已完成 \(done) 项，共 \(total) 项")
    }
}

private func todayWidgetDate(_ date: Date) -> String {
    let parts = Calendar.current.dateComponents([.month, .day, .weekday], from: date)
    let weekdays = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
    let index = max(0, min(6, (parts.weekday ?? 1) - 1))
    return "\(parts.month ?? 1)月\(parts.day ?? 1)日 · \(weekdays[index])"
}

private func widgetHeaderTitle(_ digest: TodayDigest) -> String {
    switch digest.mode {
    case .today: "今天"
    case .upcoming: "接下来"
    case .empty: "今天"
    }
}

private func widgetCountLabel(_ digest: TodayDigest) -> String {
    switch digest.mode {
    case .today: digest.remainingCount == 0 ? "都完成了" : "项待完成"
    case .upcoming: "项在后面"
    case .empty: "今天没有安排"
    }
}

private func widgetRows(_ digest: TodayDigest, limit: Int) -> [TaskSnapshot] {
    Array(digest.displayTasks.prefix(limit))
}

private struct WidgetTaskRow: View {
    let task: TaskSnapshot
    let now: Date
    var compact = false

    var body: some View {
        HStack(spacing: compact ? 4 : 5) {
            WidgetCheckButton(task: task, size: compact ? 16.5 : 18.5)

            Link(destination: ShixuDeepLink.url(for: .task(task.id))) {
                VStack(alignment: .leading, spacing: compact ? 0 : 2) {
                    WidgetTaskTitle(task: task, fontSize: compact ? 12 : 12.5)

                    if !compact {
                        WidgetTaskMetadata(task: task, now: now)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(task.title)，\(task.isCompleted ? "已完成" : "未完成")")
            .accessibilityHint("在云中札记中打开任务")

            Button(intent: DeleteTaskIntent(taskID: task.id.uuidString)) {
                Image(systemName: "trash")
                    .font(.system(size: compact ? 9.5 : 10.5, weight: .medium))
                    .foregroundStyle(Color.shixuWidgetDanger)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("删除 \(task.title)")
            .accessibilityHint("立即删除，不再确认")
        }
    }
}

private struct WidgetTaskTitle: View {
    let task: TaskSnapshot
    let fontSize: CGFloat

    var body: some View {
        Text(task.title)
            .font(.system(size: fontSize, weight: .medium))
            .foregroundStyle(task.isCompleted ? Color.shixuWidgetSecondaryText : Color.shixuWidgetText)
            .lineLimit(1)
            .overlay(alignment: .leading) {
                if task.isCompleted {
                    // On macOS, a Text's .strikethrough is not drawn in a
                    // widget until the link is hovered. Draw the rule as
                    // its own view instead so every completed title has it.
                    GeometryReader { geometry in
                        Rectangle()
                            .fill(Color.shixuWidgetSecondaryText)
                            .frame(width: geometry.size.width, height: 1)
                            .position(
                                x: geometry.size.width / 2,
                                y: geometry.size.height * 0.52
                            )
                    }
                    .allowsHitTesting(false)
                }
            }
    }
}

private struct WidgetTaskMetadata: View {
    let task: TaskSnapshot
    let now: Date
    var fontSize: CGFloat = 9.5
    var includesDue = true
    var dueOverride: String? = nil

    private var isOverdue: Bool {
        TaskDateText.isOverdue(task, now: now)
    }

    private var dueShortText: String? {
        guard let due = task.dueDate else { return nil }
        if isOverdue { return "已逾期" }
        return task.dueHasTime ? TaskDateText.clock(due) : "全天"
    }

    var body: some View {
        HStack(spacing: 5) {
            if includesDue, let dueText = dueOverride ?? dueShortText {
                Text(dueText)
                    .foregroundStyle(isOverdue ? Color.shixuWidgetDanger : Color.shixuWidgetSecondaryText)
                Circle()
                    .fill(Color.shixuWidgetSecondaryText.opacity(0.72))
                    .frame(width: 2.5, height: 2.5)
            }
            Circle()
                .fill(task.listColor.color)
                .frame(width: 5.5, height: 5.5)
            Text(task.listName)
                .foregroundStyle(Color.shixuWidgetSecondaryText)
            if task.subtaskTotal > 0 {
                Image(systemName: "checklist")
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundStyle(Color.shixuWidgetSecondaryText)
                Text("\(task.subtaskCompleted)/\(task.subtaskTotal)")
                    .foregroundStyle(Color.shixuWidgetSecondaryText)
                    .monospacedDigit()
            }
        }
        .font(.system(size: fontSize, weight: .medium))
        .lineLimit(1)
    }
}

// MARK: - Small

private struct SmallTodayWidgetView: View {
    let entry: ShixuEntry

    private var digest: TodayDigest { entry.digest }
    private var rows: [TaskSnapshot] { widgetRows(digest, limit: 2) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(Color.shixuWidgetInk)
                        .frame(width: 5, height: 5)
                    Text(widgetHeaderTitle(digest))
                        .font(.system(size: 13, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.shixuWidgetText)
                }
                Spacer(minLength: 4)
                Text(todayWidgetDate(entry.date))
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(Color.shixuWidgetSecondaryText)
                    .lineLimit(1)
            }

            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(digest.remainingCount)")
                    .font(.system(size: 44, weight: .semibold, design: .serif))
                    .monospacedDigit()
                    .foregroundStyle(Color.shixuWidgetText)
                    .minimumScaleFactor(0.8)
                Text(widgetCountLabel(digest))
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.shixuWidgetSecondaryText)
                    .lineLimit(1)
            }
            .padding(.top, compactSpacing)

            if digest.mode == .today {
                WidgetProgressBar(progress: digest.progress)
                    .padding(.top, 4)
            }

            Spacer(minLength: 7)

            if rows.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text("把今天留白")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color.shixuWidgetText)
                    Text("也是一种安排。")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.shixuWidgetSecondaryText)
                }
            } else {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(rows) { task in
                        WidgetTaskRow(task: task, now: entry.date, compact: true)
                    }
                }
            }
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 14)
    }

    private var compactSpacing: CGFloat {
        digest.mode == .today ? 2 : 5
    }
}

// MARK: - Medium

private struct MediumTodayWidgetView: View {
    let entry: ShixuEntry

    private var digest: TodayDigest { entry.digest }
    private var rows: [TaskSnapshot] { widgetRows(digest, limit: 3) }
    private var overflow: Int { max(0, digest.remainingCount - rows.filter { !$0.isCompleted }.count) }

    var body: some View {
        HStack(spacing: 0) {
            statsColumn
                .frame(width: 112, alignment: .leading)

            Rectangle()
                .fill(Color.shixuWidgetHairline.opacity(0.85))
                .frame(width: 1)
                .padding(.vertical, 1)
                .padding(.horizontal, 15)

            taskColumn
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
    }

    private var statsColumn: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Circle()
                    .fill(Color.shixuWidgetInk)
                    .frame(width: 5, height: 5)
                Text(widgetHeaderTitle(digest))
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundStyle(Color.shixuWidgetText)
            }
            Text(todayWidgetDate(entry.date))
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color.shixuWidgetSecondaryText)
                .padding(.top, 2)

            Spacer(minLength: 5)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(digest.remainingCount)")
                    .font(.system(size: 45, weight: .semibold, design: .serif))
                    .monospacedDigit()
                    .foregroundStyle(Color.shixuWidgetText)
                Text(digest.mode == .today ? "项待完成" : (digest.mode == .upcoming ? "项在后面" : "今天没有安排"))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.shixuWidgetSecondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            if digest.mode == .today {
                WidgetProgressBar(progress: digest.progress)
                    .padding(.top, 2)
                Text("已完成 \(digest.completedCount) / \(digest.totalCount)")
                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Color.shixuWidgetSecondaryText)
                    .padding(.top, 5)
            } else {
                Text(digest.mode == .upcoming ? "提前看看，慢慢准备。" : "留一点空白给生活。")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.shixuWidgetSecondaryText)
                    .padding(.top, 6)
            }
        }
    }

    private var taskColumn: some View {
        VStack(alignment: .leading, spacing: 4) {
            if rows.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("今天清空了")
                        .font(.system(size: 14, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.shixuWidgetText)
                    Text("做得好。把剩下的时间留给重要的事。")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.shixuWidgetSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            } else {
                ForEach(rows) { task in
                    WidgetTaskRow(task: task, now: entry.date)
                }
                if digest.mode == .today && digest.remainingCount > rows.count {
                    Text("还有 \(digest.remainingCount - rows.filter { !$0.isCompleted }.count) 项")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundStyle(Color.shixuWidgetSecondaryText)
                        .padding(.leading, 26)
                        .padding(.top, 1)
                }
                Spacer(minLength: 0)
                Text("圆圈完成 · 标题打开 · 垃圾桶删除")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Color.shixuWidgetSecondaryText.opacity(0.8))
                    .padding(.leading, 1)
            }
        }
        .padding(.top, 1)
    }
}

// MARK: - Large

private struct LargeTodayWidgetView: View {
    let entry: ShixuEntry

    private var digest: TodayDigest { entry.digest }
    private var rows: [TaskSnapshot] { widgetRows(digest, limit: 5) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            Rectangle()
                .fill(Color.shixuWidgetHairline.opacity(0.85))
                .frame(height: 1)
                .padding(.top, 13)
                .padding(.bottom, 10)

            if rows.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("今天很轻")
                        .font(.system(size: 21, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.shixuWidgetText)
                    Text("没有排定的事。把今天留白，或者去给未来安排一件想做的事。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Color.shixuWidgetSecondaryText)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 12)
            } else {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(rows) { task in
                        WidgetTaskRow(task: task, now: entry.date)
                    }
                }
                if digest.mode == .today && digest.remainingCount > rows.filter({ !$0.isCompleted }).count {
                    let activeShown = rows.filter { !$0.isCompleted }.count
                    if digest.remainingCount > activeShown {
                        Text("还有 \(digest.remainingCount - activeShown) 项待完成")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.shixuWidgetSecondaryText)
                            .padding(.leading, 26)
                            .padding(.top, 7)
                    }
                }
            }

            Spacer(minLength: 6)

            HStack(spacing: 6) {
                Image(systemName: "hand.tap")
                    .font(.system(size: 9.5, weight: .medium))
                Text("圆圈完成 · 标题打开 · 垃圾桶删除")
                    .font(.system(size: 9.5, weight: .medium))
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 9.5, weight: .semibold))
            }
            .foregroundStyle(Color.shixuWidgetSecondaryText.opacity(0.85))
        }
        .padding(20)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(Color.shixuWidgetInk)
                        .frame(width: 5, height: 5)
                    Text(widgetHeaderTitle(digest))
                        .font(.system(size: 13, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.shixuWidgetText)
                    Text(todayWidgetDate(entry.date))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Color.shixuWidgetSecondaryText)
                        .padding(.leading, 3)
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(digest.remainingCount)")
                        .font(.system(size: 49, weight: .semibold, design: .serif))
                        .monospacedDigit()
                        .foregroundStyle(Color.shixuWidgetText)
                    Text(widgetCountLabel(digest))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.shixuWidgetSecondaryText)
                }
                .padding(.top, 3)
            }
            Spacer(minLength: 8)
            if digest.mode == .today {
                WidgetProgressRing(done: digest.completedCount, total: digest.totalCount)
                    .padding(.top, 7)
            } else if digest.mode == .upcoming {
                Image(systemName: "sunrise")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(Color.shixuWidgetInk)
                    .padding(.top, 16)
                    .padding(.trailing, 4)
            }
        }
    }
}

// MARK: - Extra Large

private enum ExtraLargeMetrics {
    static let rowLimit = 5
    static let rowHeight: CGFloat = 31
    static let rowGap: CGFloat = 3
    static let checkSize: CGFloat = 18.5
    static let columnGap: CGFloat = 16
}

private struct ExtraLargeTodayWidgetView: View {
    let entry: ShixuEntry

    private var digest: TodayDigest { entry.digest }
    private var isUpcoming: Bool { digest.mode == .upcoming }

    private var todayRows: [TaskSnapshot] {
        switch digest.mode {
        case .today:
            let finished = digest.completedToday.sorted { lhs, rhs in
                let left = lhs.completedAt ?? .distantPast
                let right = rhs.completedAt ?? .distantPast
                if left != right { return left < right }
                return lhs.id.uuidString < rhs.id.uuidString
            }
            return Array((digest.activeTasks + finished).prefix(ExtraLargeMetrics.rowLimit))
        case .upcoming:
            return Array(digest.upcomingTasks.prefix(ExtraLargeMetrics.rowLimit))
        case .empty:
            return []
        }
    }

    private var unscheduledRows: [TaskSnapshot] {
        Array(digest.unscheduledTasks.prefix(ExtraLargeMetrics.rowLimit))
    }

    private var todayOverflow: Int {
        switch digest.mode {
        case .today:
            max(0, digest.remainingCount - todayRows.filter { !$0.isCompleted }.count)
        case .upcoming:
            max(0, digest.upcomingTasks.count - todayRows.count)
        case .empty:
            0
        }
    }

    private var unscheduledOverflow: Int {
        max(0, digest.unscheduledTasks.count - unscheduledRows.count)
    }

    private var leftColumnTitle: String {
        isUpcoming ? "即将到来" : "今日待办"
    }

    private var leftOverflowLabel: String {
        isUpcoming ? "还有 \(todayOverflow) 项在后面" : "还有 \(todayOverflow) 项待办"
    }

    private var hasAnyRows: Bool {
        !todayRows.isEmpty || !unscheduledRows.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            topStrip

            Rectangle()
                .fill(Color.shixuWidgetHairline.opacity(0.85))
                .frame(height: 1)
                .padding(.top, 8)
                .padding(.bottom, 11)

            HStack(alignment: .top, spacing: 0) {
                taskColumn(
                    title: leftColumnTitle,
                    rows: todayRows,
                    overflow: todayOverflow,
                    overflowLabel: leftOverflowLabel,
                    emptyTitle: "今天很轻",
                    emptyMessage: "留一点空白给生活。",
                    showsDay: isUpcoming
                )

                Rectangle()
                    .fill(Color.shixuWidgetHairline.opacity(0.85))
                    .frame(width: 1)
                    .padding(.horizontal, ExtraLargeMetrics.columnGap)

                taskColumn(
                    title: "未安排事项",
                    rows: unscheduledRows,
                    overflow: unscheduledOverflow,
                    overflowLabel: "还有 \(unscheduledOverflow) 项未安排",
                    emptyTitle: "这里还空着",
                    emptyMessage: "想到什么，记下来也不迟。",
                    showsDay: false
                )
            }
            .frame(maxHeight: .infinity, alignment: .top)

            footer
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
    }

    private var topStrip: some View {
        HStack(alignment: .center, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(digest.remainingCount)")
                    .font(.system(size: 46, weight: .semibold, design: .serif))
                    .monospacedDigit()
                    .foregroundStyle(Color.shixuWidgetText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                Text(widgetCountLabel(digest))
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Color.shixuWidgetSecondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            headerAccessory
                .padding(.leading, 12)

            Spacer(minLength: 12)

            Text(todayWidgetDate(entry.date))
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(Color.shixuWidgetSecondaryText)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private var headerAccessory: some View {
        if digest.mode == .today {
            WidgetProgressRing(done: digest.completedCount, total: digest.totalCount)
        } else if digest.mode == .upcoming {
            Image(systemName: "sunrise")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Color.shixuWidgetInk)
                .accessibilityHidden(true)
        }
    }

    private func taskColumn(
        title: String,
        rows: [TaskSnapshot],
        overflow: Int,
        overflowLabel: String,
        emptyTitle: String,
        emptyMessage: String,
        showsDay: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .serif))
                .foregroundStyle(Color.shixuWidgetText)
                .padding(.bottom, 6)

            if rows.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text(emptyTitle)
                        .font(.system(size: 13, weight: .semibold, design: .serif))
                        .foregroundStyle(Color.shixuWidgetText)
                    Text(emptyMessage)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.shixuWidgetSecondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 4)
                Spacer(minLength: 0)
            } else {
                VStack(alignment: .leading, spacing: ExtraLargeMetrics.rowGap) {
                    ForEach(rows) { task in
                        ExtraLargeColumnTaskRow(task: task, now: entry.date, showsDay: showsDay)
                            .frame(height: ExtraLargeMetrics.rowHeight)
                    }
                }
                if overflow > 0 {
                    Text(overflowLabel)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.shixuWidgetSecondaryText)
                        .padding(.top, 5)
                        .padding(.leading, 28)
                }
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Image(systemName: "hand.tap")
                .font(.system(size: 10.5, weight: .medium))
            Text(hasAnyRows ? "圆圈完成 · 标题打开 · 垃圾桶删除" : "点按打开，给今天记下一件事")
                .font(.system(size: 10.5, weight: .medium))
            Spacer(minLength: 8)
            Image(systemName: "arrow.up.right")
                .font(.system(size: 10.5, weight: .semibold))
        }
        .foregroundStyle(Color.shixuWidgetSecondaryText.opacity(0.85))
        .padding(.top, 7)
    }
}

private struct ExtraLargeColumnTaskRow: View {
    let task: TaskSnapshot
    let now: Date
    let showsDay: Bool

    private var dueOverride: String? {
        guard showsDay, let due = task.dueDate else { return nil }
        let day = extraLargeDayLabel(due, relativeTo: now)
        return task.dueHasTime ? "\(day) \(TaskDateText.clock(due))" : "\(day) 全天"
    }

    var body: some View {
        HStack(spacing: 0) {
            WidgetCheckButton(task: task, size: ExtraLargeMetrics.checkSize)

            Spacer()
                .frame(width: 6)

            Link(destination: ShixuDeepLink.url(for: .task(task.id))) {
                VStack(alignment: .leading, spacing: 1) {
                    WidgetTaskTitle(task: task, fontSize: 13)
                    WidgetTaskMetadata(
                        task: task,
                        now: now,
                        fontSize: 10,
                        dueOverride: dueOverride
                    )
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(task.title)，\(task.isCompleted ? "已完成" : "未完成")")
            .accessibilityHint("在云中札记中打开任务")

            Button(intent: DeleteTaskIntent(taskID: task.id.uuidString)) {
                Image(systemName: "trash")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Color.shixuWidgetDanger)
                    .frame(width: 24, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("删除 \(task.title)")
            .accessibilityHint("立即删除，不再确认")
        }
    }
}

private func extraLargeDayLabel(_ date: Date, relativeTo now: Date) -> String {
    let calendar = Calendar.current
    let target = calendar.startOfDay(for: date)
    let today = calendar.startOfDay(for: now)
    let delta = calendar.dateComponents([.day], from: today, to: target).day ?? 0
    if delta == 1 { return "明天" }
    let parts = calendar.dateComponents([.month, .day], from: date)
    return "\(parts.month ?? 1)月\(parts.day ?? 1)日"
}
