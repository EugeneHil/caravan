from app.data import ITEMS


def test_item_screen_content(client):
    screen = client.get("/screens/item", params={"id": "3"}).json()
    assert screen["id"] == "item" and screen["title"] == ITEMS[2]["title"]
    assert "reveal_phone" in str(screen["body"])


def test_item_has_request_button(client):
    screen = client.get("/screens/item", params={"id": "3"}).json()
    buttons = [c for c in screen["body"]["children"] if c["type"] == "button"]
    assert any(b["onTap"]["type"] == "request" for b in buttons)


def test_unknown_item_is_404(client):
    assert client.get("/screens/item", params={"id": "999"}).status_code == 404
