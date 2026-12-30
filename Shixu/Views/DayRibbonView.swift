import SwiftUI
import ShixuCore

struct DayRibbonView: View {
    let timedTasks: [TaskItem]
    let allDayTasks: [TaskItem]
    let now: Date
    let onSelect: (TaskItem) -> Void

    private let calendar = Calendar.current
    private let trackInset: CGFloat = 18
    private let lineY: CGFloat = 29

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Text("今天的时间线")
                    .font(.shixuUI(size: 12, weight: .semibold))
                    .foregroundStyle(Color.shixuRibbonText)
                Spacer()
                Text("按到期时间放好的任务")
                    .font(.shixuUI(size: 10.5))
                    .foregroundStyle(Color.shixuRibbonSecondary)
            }

            timeline

            if !allDayTasks.isEmpty {
                allDayRow
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 15)
        .padding(.bottom, 15)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.shixuRibbon)
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.055), lineWidth: 1)
                )
        )
        .accessibilityElement(children: .contain)
        .accessibilityLabel("今天的时间线")
    }

    private var timeline: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let trackWidth = max(1, width - trackInset * 2)
            let nowX = xPosition(for: now, trackStart: trackInset, trackWidth: trackWidth)
            let pillX = min(max(nowX, 43), max(43, width - 43))

            ZStack(alignment: .topLeading) {
                // Axis rail
                Capsule()
                    .fill(Color.shixuRibbonLine)
                    .frame(width: trackWidth, height: 2)
                    .position(x: trackInset + trackWidth / 2, y: lineY)

                // Three-hour ticks
                ForEach(0...8, id: \.self) { index in
                    let hour = index * 3
                    let isMajor = hour % 6 == 0
                    Capsule()
                        .fill(Color.shixuRibbonSecondary.opacity(isMajor ? 0.5 : 0.24))
                        .frame(width: 1, height: isMajor ? 8 : 5)
                        .position(
                            x: trackInset + trackWidth * CGFloat(hour) / 24,
                            y: isMajor ? 21 : 22.5
                        )
                }

                // Hour labels
                ForEach([0, 6, 12, 18, 24], id: \.self) { hour in
                    Text(String(format: "%02d:00", hour))
                        .font(.system(size: 9.5, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.shixuRibbonSecondary.opacity(0.86))
                        .position(
                            x: trackInset + trackWidth * CGFloat(hour) / 24,
                            y: 8
                        )
                }

                // The present moment, marked in citron.
                Capsule()
                    .fill(Color.shixuChalk.opacity(0.82))
                    .frame(width: 1.5, height: 22)
                    .position(x: nowX, y: lineY)

                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.shixuChalk)
                        .frame(width: 4, height: 4)
                    Text("现在 \(TaskDateText.clock(now, calendar: calendar))")
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                }
                .foregroundStyle(Color.shixuChalk)
                .padding(.horizontal, 7)
                .frame(height: 20)
                .background(Capsule().fill(Color.shixuChalk.opacity(0.15)))
                .position(x: pillX, y: 54)

                // Task markers. Markers in the same minute fan out vertically.
                ForEach(markers) { marker in
                    Button {
                        onSelect(marker.task)
                    } label: {
                        ZStack {
                            if TaskDateText.isOverdue(marker.task, now: now, calendar: calendar) {
                                Circle()
                                    .stroke(Color.shixuChalk, lineWidth: 1.3)
                                    .frame(width: 18, height: 18)
                            }
                            Circle()
                                .fill((marker.task.list?.color.color ?? Color.shixuChalk).opacity(marker.task.isCompleted ? 0.45 : 1))
                                .frame(width: 10, height: 10)
                                .overlay(
                                    Circle()
                                        .stroke(Color.shixuRibbon, lineWidth: 2)
                                        .padding(-1)
                                )
                            if marker.task.isCompleted {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 5.5, weight: .bold))
                                    .foregroundStyle(Color.shixuChalk)
                                    .accessibilityHidden(true)
                            }
                        }
                        .frame(width: 24, height: 24)
                        .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .shixuPointingHand()
                    .help("\(TaskDateText.clock(marker.dueDate, calendar: calendar)) · \(marker.task.title)")
                    .accessibilityLabel("\(TaskDateText.clock(marker.dueDate, calendar: calendar))，\(marker.task.title)")
                    .position(
                        x: trackInset + trackWidth * marker.fraction,
                        y: lineY + marker.laneOffset
                    )
                }

                if timedTasks.isEmpty && allDayTasks.isEmpty {
                    Text("今天还没有到期的任务")
                        .font(.shixuUI(size: 10.5))
                        .foregroundStyle(Color.shixuRibbonSecondary.opacity(0.72))
                        .position(x: width / 2, y: 48)
                }
            }
        }
        .frame(height: 70)
    }

    private var allDayRow: some View {
        HStack(spacing: 7) {
            Text("全天")
                .font(.shixuUI(size: 10, weight: .semibold))
                .foregroundStyle(Color.shixuRibbonSecondary)
                .padding(.trailing, 2)
            ForEach(Array(allDayTasks.prefix(3))) { task in
                Button {
                    onSelect(task)
                } label: {
                    HStack(spacing: 5) {
                        if task.isCompleted {
                            Image(systemName: "checkmark")
                                .font(.system(size: 7, weight: .bold))
                                .foregroundStyle(Color.shixuChalk)
                                .accessibilityHidden(true)
                        } else {
                            Circle()
                                .fill(task.list?.color.color ?? Color.shixuChalk)
                                .frame(width: 5, height: 5)
                        }
                        Text(task.title)
                            .font(.shixuUI(size: 10.5, weight: .medium))
                            .lineLimit(1)
                            .strikethrough(task.isCompleted, color: Color.shixuRibbonSecondary)
                    }
                    .foregroundStyle(Color.shixuRibbonText.opacity(task.isCompleted ? 0.55 : 0.9))
                    .padding(.horizontal, 8)
                    .frame(height: 23)
                    .background(Capsule().fill(Color.white.opacity(task.isCompleted ? 0.035 : 0.07)))
                }
                .buttonStyle(.plain)
                .shixuPointingHand()
                .help(task.title)
            }
            if allDayTasks.count > 3 {
                Text("+\(allDayTasks.count - 3)")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.shixuRibbonSecondary)
            }
            Spacer(minLength: 0)
        }
    }

    private var markers: [TimelineMarker] {
        let sorted = timedTasks
            .filter { $0.dueDate != nil }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
        var laneCountByMinute: [Int: Int] = [:]
        let offsets: [CGFloat] = [0, -9, 9, -18, 18]
        return sorted.compactMap { task in
            guard let due = task.dueDate else { return nil }
            let parts = calendar.dateComponents([.hour, .minute], from: due)
            let minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            let index = laneCountByMinute[minutes, default: 0]
            laneCountByMinute[minutes] = index + 1
            return TimelineMarker(
                task: task,
                dueDate: due,
                fraction: min(1, max(0, CGFloat(minutes) / (24 * 60))),
                laneOffset: offsets[index % offsets.count]
            )
        }
    }

    private func xPosition(for date: Date, trackStart: CGFloat, trackWidth: CGFloat) -> CGFloat {
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        let hours = Double(parts.hour ?? 0)
        let minutes = Double(parts.minute ?? 0)
        let seconds = Double(parts.second ?? 0)
        let totalSeconds: Double = hours * 3600 + minutes * 60 + seconds
        let fraction: Double = min(1.0, max(0.0, totalSeconds / 86_400.0))
        return trackStart + trackWidth * CGFloat(fraction)
    }
}

private struct TimelineMarker: Identifiable {
    let task: TaskItem
    let dueDate: Date
    let fraction: CGFloat
    let laneOffset: CGFloat

    var id: UUID { task.id }
}
