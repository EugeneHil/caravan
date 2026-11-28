from app.data import ITEMS


def _walk(node):
    yield node
    for child in node.get("children", []):
        yield from _walk(child)


def test_item_screen_content(client):
    screen = client.get("/screens/item", params={"id": "3"}).json()
    assert screen["id"] == "item" and screen["title"] == ITEMS[2]["title"]
    assert "reveal_phone" in str(screen["body"])


def test_hero_image_is_full_bleed_and_controls_are_padded(client):
    body = client.get("/screens/item", params={"id": "3"}).json()["body"]
    assert body["style"]["padding"] == 0
    first = body["children"][0]
    assert first["type"] == "image", "hero image must stay full-bleed"
    controls = body["children"][1]
    assert controls["type"] == "column"
    assert controls["style"]["padding"] == 16, "controls must have feed-like padding"
    types = [c["type"] for c in controls["children"]]
    assert "card" in types and "button" in types


def test_item_has_request_button(client):
    screen = client.get("/screens/item", params={"id": "3"}).json()
    buttons = [c for c in _walk(screen["body"]) if c["type"] == "button"]
    assert any(b["onTap"]["type"] == "request" for b in buttons)


def test_unknown_item_is_404(client):
    assert client.get("/screens/item", params={"id": "999"}).status_code == 404
