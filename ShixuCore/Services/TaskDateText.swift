import Foundation

public enum TaskDateText {
    private static let shortWeekdays = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
    private static let longWeekdays = ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"]

    public static func isOverdue(dueDate: Date, hasTime: Bool, now: Date, calendar: Calendar = .current) -> Bool {
        if hasTime {
            return dueDate < now
        }
        return calendar.startOfDay(for: dueDate) < calendar.startOfDay(for: now)
    }

    public static func isOverdue(_ task: TaskItem, now: Date, calendar: Calendar = .current) -> Bool {
        guard let dueDate = task.dueDate, !task.isCompleted else { return false }
        return isOverdue(dueDate: dueDate, hasTime: task.dueHasTime, now: now, calendar: calendar)
    }

    public static func isOverdue(_ snapshot: TaskSnapshot, now: Date, calendar: Calendar = .current) -> Bool {
        guard let dueDate = snapshot.dueDate, !snapshot.isCompleted else { return false }
        return isOverdue(dueDate: dueDate, hasTime: snapshot.dueHasTime, now: now, calendar: calendar)
    }

    public static func clock(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }

    /// "12月25日 · 周五"
    public static func headerDate(_ date: Date, relativeTo now: Date = .now, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
        let month = parts.month ?? 1
        let day = parts.day ?? 1
        let weekdayIndex = max(0, min(6, (parts.weekday ?? 1) - 1))
        let nowYear = calendar.component(.year, from: now)
        if (parts.year ?? nowYear) == nowYear {
            return "\(month)月\(day)日 · \(shortWeekdays[weekdayIndex])"
        }
        return "\(parts.year ?? nowYear)年\(month)月\(day)日 · \(shortWeekdays[weekdayIndex])"
    }

    /// "12月25日 · 星期五"
    public static func fullDate(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.month, .day, .weekday], from: date)
        let weekdayIndex = max(0, min(6, (parts.weekday ?? 1) - 1))
        return "\(parts.month ?? 1)月\(parts.day ?? 1)日 · \(longWeekdays[weekdayIndex])"
    }

    /// Relative day name, followed by date and short weekday for dates that are not today or tomorrow.
    public static func dayLabel(for date: Date, relativeTo now: Date, calendar: Calendar = .current) -> String {
        let target = calendar.startOfDay(for: date)
        let today = calendar.startOfDay(for: now)
        let delta = calendar.dateComponents([.day], from: today, to: target).day ?? 0
        switch delta {
        case 0: return "今天"
        case 1: return "明天"
        case -1: return "昨天"
        default: break
        }
        let parts = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
        let month = parts.month ?? 1
        let day = parts.day ?? 1
        let weekday = shortWeekdays[max(0, min(6, (parts.weekday ?? 1) - 1))]
        if (parts.year ?? calendar.component(.year, from: now)) == calendar.component(.year, from: now) {
            return "\(month)月\(day)日 · \(weekday)"
        }
        return "\(parts.year ?? 0)年\(month)月\(day)日 · \(weekday)"
    }

    /// "今天 17:30", "明天", "12月26日 · 周六 09:00" ...
    public static func dueLabel(
        for date: Date,
        hasTime: Bool,
        relativeTo now: Date = .now,
        calendar: Calendar = .current
    ) -> String {
        let day = dayLabel(for: date, relativeTo: now, calendar: calendar)
        return hasTime ? "\(day) \(clock(date, calendar: calendar))" : day
    }

    public static func dueLabel(for task: TaskItem, relativeTo now: Date = .now, calendar: Calendar = .current) -> String? {
        guard let dueDate = task.dueDate else { return nil }
        return dueLabel(for: dueDate, hasTime: task.dueHasTime, relativeTo: now, calendar: calendar)
    }

    public static func dueLabel(for snapshot: TaskSnapshot, relativeTo now: Date = .now, calendar: Calendar = .current) -> String? {
        guard let dueDate = snapshot.dueDate else { return nil }
        return dueLabel(for: dueDate, hasTime: snapshot.dueHasTime, relativeTo: now, calendar: calendar)
    }

    public static func reminderLabel(for date: Date, relativeTo now: Date = .now, calendar: Calendar = .current) -> String {
        "\(dayLabel(for: date, relativeTo: now, calendar: calendar)) \(clock(date, calendar: calendar))"
    }

    public static func notificationDueText(
        dueDate: Date,
        hasTime: Bool,
        relativeTo reference: Date,
        calendar: Calendar = .current
    ) -> String {
        if isOverdue(dueDate: dueDate, hasTime: hasTime, now: reference, calendar: calendar) {
            return "已经到期"
        }
        let day = dayLabel(for: dueDate, relativeTo: reference, calendar: calendar)
        return hasTime ? "\(day) \(clock(dueDate, calendar: calendar)) 到期" : "\(day)到期"
    }

    public static func startOfTomorrow(now: Date = .now, calendar: Calendar = .current) -> Date {
        let today = calendar.startOfDay(for: now)
        return calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86_400)
    }

    public static func date(onDayOf reference: Date, hour: Int, minute: Int = 0, calendar: Calendar = .current) -> Date {
        let day = calendar.startOfDay(for: reference)
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }
}
