from app.data import ITEMS


def test_reveal_phone_returns_sheet(client):
    phone = ITEMS[2]["phone"]
    res = client.post("/actions", json={"kind": "reveal_phone", "itemId": "3"})
    assert res.status_code == 200
    action = res.json()
    assert action["type"] == "sheet" and phone in str(action["body"])
    assert any(c["type"] == "button" and c["onTap"]["url"].startswith("tel:")
               for c in action["body"]["children"])


def test_unknown_item_404(client):
    assert client.post("/actions", json={"kind": "reveal_phone", "itemId": "999"}).status_code == 404


def test_unknown_kind_400(client):
    assert client.post("/actions", json={"kind": "nope"}).status_code == 400
