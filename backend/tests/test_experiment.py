def test_feed_has_no_banner_by_default(client):
    screen = client.get("/screens/feed").json()
    assert "Experiment" not in str(screen["body"])


def test_experiment_changes_layout(client):
    assert client.post("/admin/experiment", json={"enabled": True}).json() == {"enabled": True}
    body = client.get("/screens/feed").json()["body"]
    assert any(c["type"] == "card" and "Experiment" in str(c) for c in body["children"])
    assert any(c["type"] == "row" for c in body["children"])  # compact primitive cards


def test_get_experiment_state(client):
    assert client.get("/admin/experiment").json() == {"enabled": False}
