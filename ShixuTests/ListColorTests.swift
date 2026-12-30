import XCTest
@testable import ShixuCore

final class ListColorTests: XCTestCase {
    func testLegacyRawValuesRemainStable() {
        XCTAssertEqual(ListColor.ink.rawValue, "ink")
        XCTAssertEqual(ListColor.slate.rawValue, "slate")
        XCTAssertEqual(ListColor.stone.rawValue, "stone")
        XCTAssertEqual(ListColor.sand.rawValue, "sand")
        XCTAssertEqual(ListColor.mist.rawValue, "mist")
    }

    func testBrightPaletteAddsFiveNamedChoices() {
        let bright: [ListColor] = [.rose, .coral, .amber, .mint, .sky]
        XCTAssertEqual(
            ListColor.allCases,
            [.ink, .slate, .stone, .sand, .mist, .rose, .coral, .amber, .mint, .sky]
        )
        XCTAssertEqual(bright.map(\.name), ["樱粉", "珊瑚", "琥珀", "薄荷", "晴空"])
        XCTAssertEqual(Set(ListColor.allCases.map(\.rawValue)).count, 10)
        XCTAssertEqual(Set(ListColor.allCases.map(\.name)).count, 10)
    }

    @MainActor
    func testBrightListColorPersistsThroughStore() throws {
        let (store, _, _) = try makeTestStore()
        let list = try XCTUnwrap(store.createList(name: "灵感", color: .amber))
        XCTAssertEqual(list.color, .amber)
        XCTAssertEqual(list.colorRaw, "amber")

        store.updateList(list, name: "灵感", color: .sky)
        store.flush()
        store.reloadFromDisk()

        let reloaded = try XCTUnwrap(store.list(id: list.id))
        XCTAssertEqual(reloaded.color, .sky)
        XCTAssertEqual(reloaded.colorRaw, "sky")
    }
}
