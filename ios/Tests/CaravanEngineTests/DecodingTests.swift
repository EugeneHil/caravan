import XCTest
@testable import CaravanEngine

final class DecodingTests: XCTestCase {
    let json = """
    {"id":"feed","title":"Caravan","body":{"type":"column","style":{"padding":16,"spacing":12},
     "children":[
       {"type":"searchBar","placeholder":"Search"},
       {"type":"mysteryBox","color":"purple"},
       {"type":"itemCard","id":"3","imageUrl":"https://x/3.jpg","title":"Old guitar",
        "price":"$120","subtitle":"Downtown","badge":"New","category":"outdoors",
        "onTap":{"type":"navigate","screen":"item","params":{"id":"3"}}}]}}
    """

    func testDecodesScreenTree() throws {
        let screen = try JSONDecoder().decode(CaravanScreen.self, from: Data(json.utf8))
        XCTAssertEqual(screen.body.children?.count, 3)
        let card = screen.body.children![2]
        XCTAssertEqual(card.title, "Old guitar")
        XCTAssertEqual(card.onTap?.params?["id"], "3")
        XCTAssertEqual(screen.body.style?.padding, 16)
    }

    func testUnknownTypeStillDecodes() throws {
        let screen = try JSONDecoder().decode(CaravanScreen.self, from: Data(json.utf8))
        XCTAssertEqual(screen.body.children![1].type, "mysteryBox")
    }

    func testElementWithoutOptionalsDecodes() throws {
        let el = try JSONDecoder().decode(CaravanElement.self, from: Data(#"{"type":"divider"}"#.utf8))
        XCTAssertNil(el.style)
    }

    func testAllActionTypesDecode() throws {
        let cases = """
        [{"type":"navigate","screen":"item","params":{"id":"1"}},
         {"type":"openUrl","url":"https://example.com"},
         {"type":"toast","text":"Done"},
         {"type":"sheet","body":{"type":"text","text":"Hi"}},
         {"type":"request","payload":{"kind":"reveal_phone","itemId":"1"}}]
        """
        let actions = try JSONDecoder().decode([CaravanAction].self, from: Data(cases.utf8))
        XCTAssertEqual(actions.map(\.type), ["navigate", "openUrl", "toast", "sheet", "request"])
    }
}
