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
        // Design-token type scale: title/headline 15 semibold, body 13, caption 11.
        XCTAssertEqual(mapFont(CaravanStyle(font: "title")), Font.system(size: 15, weight: .semibold))
        XCTAssertEqual(mapFont(CaravanStyle(font: "headline")), Font.system(size: 15, weight: .semibold))
        XCTAssertEqual(mapFont(CaravanStyle(font: "body", weight: "bold")), Font.system(size: 13, weight: .bold))
        XCTAssertEqual(mapFont(CaravanStyle(font: "caption")), Font.system(size: 11))
        XCTAssertEqual(mapFont(nil), Font.system(size: 13))
        XCTAssertEqual(mapFont(CaravanStyle(size: 22)), Font.system(size: 22))
        XCTAssertEqual(mapFont(CaravanStyle(weight: "bold", size: 22)), Font.system(size: 22, weight: .bold))
    }

    func testDarkThemeUsesGraphiteColors() {
        XCTAssertEqual(CaravanTheme.backgroundDark, Color(red: 28 / 255, green: 28 / 255, blue: 30 / 255))
        XCTAssertEqual(CaravanTheme.accentDark, Color(red: 118 / 255, green: 182 / 255, blue: 1))
        XCTAssertEqual(CaravanTheme.buttonFillDark, Color(red: 53 / 255, green: 53 / 255, blue: 55 / 255))
        XCTAssertEqual(mapBackground("accentSoft"), CaravanTheme.accent.opacity(0.12))
        XCTAssertNotEqual(mapBackground("card"), Color.clear)
    }

    func testCornerRadiusScale() {
        XCTAssertEqual(Radius.sm, 6)
        XCTAssertEqual(Radius.md, 10)
        XCTAssertEqual(Radius.lg, 14)
    }

    func testUnknownElementConstructsPlaceholderView() {
        let el = try! JSONDecoder().decode(CaravanElement.self, from: Data(#"{"type":"mysteryBox"}"#.utf8))
        _ = ElementView(el, handler: StubHandler()).body  // force evaluation — must not crash
        XCTAssertEqual(PlaceholderView(element: el).caption, "Unknown: mysteryBox")
    }
}
