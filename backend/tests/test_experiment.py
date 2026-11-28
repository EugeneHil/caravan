def test_feed_has_no_banner_by_default(client):
    screen = client.get("/screens/feed").json()
    assert "Experiment" not in str(screen["body"])


def test_experiment_changes_layout(client):
    assert client.post("/admin/experiment", json={"enabled": True}).json() == {"enabled": True}
    body = client.get("/screens/feed").json()["body"]
    cards = [c for c in body["children"] if c["type"] == "card"]
    banner = [c for c in cards if "Experiment" in str(c)]
    compact_cards = [c for c in cards if c not in banner]
    assert banner, "promo banner must be prepended"
    assert compact_cards, "items must become compact primitive cards"
    assert all(any(g["type"] == "row" for g in c["children"]) for c in compact_cards)
    assert not any(c["type"] == "itemCard" for c in body["children"]), (
        "rich itemCard elements must be replaced by primitive-built cards"
    )


def test_get_experiment_state(client):
    assert client.get("/admin/experiment").json() == {"enabled": False}
