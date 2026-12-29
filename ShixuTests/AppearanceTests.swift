import XCTest
@testable import ShixuCore

final class AppearanceTests: XCTestCase {
    func testMissingPreferenceDefaultsToFollowingSystem() {
        let (defaults, suiteName) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertEqual(ShixuAppearance.stored(in: defaults), .system)
    }

    func testUnknownStoredValueFallsBackToFollowingSystem() {
        let (defaults, suiteName) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set("sepia", forKey: ShixuAppearance.defaultsKey)

        XCTAssertEqual(ShixuAppearance.stored(in: defaults), .system)
    }

    func testEveryAppearanceRoundTripsThroughDefaults() {
        let (defaults, suiteName) = makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        for appearance in ShixuAppearance.allCases {
            ShixuAppearance.save(appearance, in: defaults)
            XCTAssertEqual(ShixuAppearance.stored(in: defaults), appearance)
        }
    }

    func testAppearanceOrderAndLabelsMatchSettingsPicker() {
        XCTAssertEqual(ShixuAppearance.allCases, [.system, .light, .dark])
        XCTAssertEqual(ShixuAppearance.allCases.map(\.title), ["跟随系统", "浅色", "深色"])
        XCTAssertEqual(ShixuAppearance.allCases.map(\.symbolName), ["desktopcomputer", "sun.max", "moon"])
    }

    private func makeDefaults() -> (defaults: UserDefaults, suiteName: String) {
        let suiteName = "com.shixu.todo.appearance-tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defaults.removePersistentDomain(forName: suiteName)
        return (defaults, suiteName)
    }
}
