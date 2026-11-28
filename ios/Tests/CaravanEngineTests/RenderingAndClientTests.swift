import SwiftUI
import ViewInspector
import XCTest
@testable import CaravanEngine

private final class StubHandler: ActionHandling {
    var handled: [CaravanAction] = []
    func handle(_ action: CaravanAction) {
        handled.append(action)
    }
}

final class RenderingAndClientTests: XCTestCase {
    @MainActor
    func testCompactCardTapDispatchesItemNavigation() throws {
        let json = #"{"type":"card","onTap":{"type":"navigate","screen":"item","params":{"id":"3"}},"children":[{"type":"row"}]}"#
        let card = try JSONDecoder().decode(CaravanElement.self, from: Data(json.utf8))
        let handler = StubHandler()
        let view = ElementView(card, handler: handler)
        try view.inspect().find(ViewType.Button.self).tap()
        XCTAssertEqual(handler.handled, [try XCTUnwrap(card.onTap)])
    }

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
