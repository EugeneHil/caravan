import pytest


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


@pytest.mark.parametrize("payload", [{}, {"enabled": "false"}, {"enabled": 0}, {"enabled": None}])
def test_invalid_flag_preserves_state(client, payload):
    client.post("/admin/experiment", json={"enabled": True}).raise_for_status()
    assert client.post("/admin/experiment", json=payload).status_code == 422
    assert client.get("/admin/experiment").json() == {"enabled": True}


def test_disabling_restores_tappable_item_cards(client):
    for enabled, expected_type in [(True, "card"), (False, "itemCard")]:
        client.post("/admin/experiment", json={"enabled": enabled}).raise_for_status()
        children = client.get("/screens/feed").json()["body"]["children"]
        cards = [node for node in children if node["type"] == expected_type and "onTap" in node]
        assert cards
        for card in cards:
            action = card["onTap"]
            assert (action["type"], action["screen"]) == ("navigate", "item")
            client.get("/screens/item", params=action["params"]).raise_for_status()
