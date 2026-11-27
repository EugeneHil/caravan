"""Screen tree builders: each screen is a plain dict following the Caravan
JSON schema (components + actions), rendered by the client's generic engine."""

from __future__ import annotations

from app.data import CATEGORIES, ITEMS


def _chip(category: str) -> dict:
    return {
        "type": "button",
        "label": category,
        "onTap": {"type": "navigate", "screen": "feed", "params": {"category": category}},
    }


def _item_card(item: dict) -> dict:
    card = {
        "type": "itemCard",
        "id": item["id"],
        "imageUrl": item["image"],
        "title": item["title"],
        "price": item["price"],
        "subtitle": item["subtitle"],
        "category": item["category"],
        "onTap": {"type": "navigate", "screen": "item", "params": {"id": item["id"]}},
    }
    if "badge" in item:
        card["badge"] = item["badge"]
    return card


def build_feed_screen(category: str | None, experiment: bool = False) -> dict:
    if category is not None and category not in CATEGORIES:
        raise KeyError(category)

    children: list[dict] = [
        {"type": "searchBar", "placeholder": "Search Caravan"},
        {
            "type": "row",
            "style": {"spacing": 8},
            "children": [_chip(c) for c in CATEGORIES],
        },
    ]
    children.extend(_item_card(item) for item in ITEMS if category in (None, item["category"]))
    return {
        "id": "feed",
        "title": "Caravan",
        "body": {
            "type": "column",
            "style": {"padding": 16, "spacing": 12},
            "children": children,
        },
    }
