import SwiftUI
import XCTest
@testable import CaravanEngine

private final class StubHandler: ActionHandling {
    var handled: [CaravanAction] = []
    func handle(_ action: CaravanAction) {
        handled.append(action)
    }
}

final class RenderingAndClientTests: XCTestCase {
    func testScreenURLBuildsQuery() {
        let url = screenURL(base: URL(string: "http://127.0.0.1:8000")!, id: "item", params: ["id": "3"])
        XCTAssertEqual(url.absoluteString, "http://127.0.0.1:8000/screens/item?id=3")
    }

    func testStyleMapping() {
        XCTAssertEqual(mapFont(CaravanStyle(font: "title")), Font.title)
        XCTAssertEqual(mapFont(CaravanStyle(font: "body", weight: "bold")), Font.body.bold())
        XCTAssertEqual(mapFont(nil), Font.body)
    }

    func testUnknownElementConstructsPlaceholderView() {
        let el = try! JSONDecoder().decode(CaravanElement.self, from: Data(#"{"type":"mysteryBox"}"#.utf8))
        _ = ElementView(el, handler: StubHandler()).body  // force evaluation — must not crash
        XCTAssertEqual(PlaceholderView(element: el).caption, "Unknown: mysteryBox")
    }
}
