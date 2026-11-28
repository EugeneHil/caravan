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

    func testThemeUsesTokenAccent() {
        XCTAssertEqual(CaravanTheme.accent, Color(red: 10 / 255, green: 132 / 255, blue: 255 / 255))
        XCTAssertEqual(mapBackground("accentSoft"), CaravanTheme.accent.opacity(0.12))
        XCTAssertNotEqual(mapBackground("card"), Color.clear)
    }

    func testButtonTokenIsDeeperThanAccentOnDarkSurfaces() {
        // Radius scale from the design tokens: sm 6, md 10, lg 14.
        XCTAssertEqual(Radius.sm, 6)
        XCTAssertEqual(Radius.md, 10)
        XCTAssertEqual(Radius.lg, 14)
        // Button fill darkens in dark mode so filled chips sit calmer on
        // dark surfaces; light mode keeps the plain accent.
        XCTAssertEqual(
            CaravanTheme.buttonFillDark,
            Color(red: 8 / 255, green: 105 / 255, blue: 204 / 255)
        )
    }

    func testUnknownElementConstructsPlaceholderView() {
        let el = try! JSONDecoder().decode(CaravanElement.self, from: Data(#"{"type":"mysteryBox"}"#.utf8))
        _ = ElementView(el, handler: StubHandler()).body  // force evaluation — must not crash
        XCTAssertEqual(PlaceholderView(element: el).caption, "Unknown: mysteryBox")
    }
}
