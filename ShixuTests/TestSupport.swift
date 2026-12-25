import Foundation
import SwiftData
@testable import ShixuCore

enum TestClock {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3600) ?? .gmt
        calendar.locale = Locale(identifier: "zh_CN")
        return calendar
    }()

    /// 2026-12-25 14:00 in Asia/Shanghai.
    static let now: Date = date(2026, 12, 25, 14, 0)

    static func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int = 0,
        _ minute: Int = 0
    ) -> Date {
        calendar.date(
            from: DateComponents(
                year: year,
                month: month,
                day: day,
                hour: hour,
                minute: minute
            )
        ) ?? .distantPast
    }
}

@MainActor
func makeTestStore(
    seedSamples: Bool = false,
    now: Date = TestClock.now,
    calendar: Calendar = TestClock.calendar,
    defaults: UserDefaults? = nil
) throws -> (store: TaskStore, container: ModelContainer, defaults: UserDefaults) {
    let container = try SharedStore.makeContainer(inMemory: true)
    let suiteName = "com.shixu.todo.tests.\(UUID().uuidString)"
    let suite = defaults ?? UserDefaults(suiteName: suiteName) ?? .standard
    suite.removePersistentDomain(forName: suiteName)
    let store = TaskStore(
        container: container,
        defaults: suite,
        seedSamples: seedSamples,
        now: now,
        calendar: calendar
    )
    return (store, container, suite)
}
