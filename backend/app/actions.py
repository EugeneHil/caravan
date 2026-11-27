"""Client action handlers: the client POSTs an action, the backend answers
with what to do next — a toast, a sheet with a UI tree, etc."""

from __future__ import annotations

from app.data import ITEMS


def _find_item(item_id: str) -> dict:
    item = next((i for i in ITEMS if i["id"] == item_id), None)
    if item is None:
        raise KeyError(item_id)
    return item


def _reveal_phone(item: dict) -> dict:
    phone = item["phone"]
    return {
        "type": "sheet",
        "body": {
            "type": "column",
            "style": {"padding": 20, "spacing": 12},
            "children": [
                {"type": "text", "text": "Seller phone", "style": {"font": "headline"}},
                {"type": "text", "text": phone, "style": {"weight": "bold", "size": 22}},
                {
                    "type": "button",
                    "label": "Call seller",
                    "onTap": {"type": "openUrl", "url": "tel:" + phone},
                },
            ],
        },
    }


def handle_action(payload: dict) -> dict:
    kind = payload.get("kind")
    if kind == "reveal_phone":
        return _reveal_phone(_find_item(str(payload.get("itemId"))))
    raise ValueError(f"unknown action kind: {kind}")
