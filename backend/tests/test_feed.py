def test_health(client):
    assert client.get("/health").json() == {"status": "ok"}


def test_feed_structure(client):
    screen = client.get("/screens/feed").json()
    assert screen["id"] == "feed" and screen["title"] == "Caravan"
    assert screen["body"]["type"] == "column"
    types = [c["type"] for c in screen["body"]["children"]]
    assert types.count("searchBar") == 1
    assert types.count("itemCard") >= 5


def test_feed_category_filter(client):
    screen = client.get("/screens/feed", params={"category": "electronics"}).json()
    cards = [c for c in screen["body"]["children"] if c["type"] == "itemCard"]
    assert cards and all(c["category"] == "electronics" for c in cards)


def test_unknown_category_is_404(client):
    assert client.get("/screens/feed", params={"category": "nope"}).status_code == 404
