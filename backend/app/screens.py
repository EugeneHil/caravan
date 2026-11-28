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


def _promo_banner() -> dict:
    return {
        "type": "card",
        "style": {"background": "accentSoft"},
        "children": [
            {
                "type": "column",
                "style": {"spacing": 6},
                "children": [
                    {"type": "badge", "text": "Experiment"},
                    {
                        "type": "text",
                        "text": "Caravan Pro day: free delivery on everything today!",
                        "style": {"font": "headline"},
                    },
                ],
            }
        ],
    }


def _compact_item_card(item: dict) -> dict:
    """Card built purely from primitives — proves layout changes need no app update."""
    return {
        "type": "card",
        "onTap": {"type": "navigate", "screen": "item", "params": {"id": item["id"]}},
        "children": [
            {
                "type": "row",
                "style": {"spacing": 12},
                "children": [
                    {
                        "type": "image",
                        "imageUrl": item["image"],
                        "style": {"height": 96, "width": 96, "cornerRadius": 10},
                    },
                    {
                        "type": "column",
                        "style": {"spacing": 4},
                        "children": [
                            {
                                "type": "text",
                                "text": item["title"],
                                "style": {"font": "body", "weight": "bold"},
                            },
                            {
                                "type": "text",
                                "text": item["price"],
                                "style": {"color": "accent", "weight": "bold"},
                            },
                            {
                                "type": "text",
                                "text": item["subtitle"],
                                "style": {"color": "secondary", "font": "caption"},
                            },
                        ],
                    },
                ],
            }
        ],
    }


def build_item_screen(item_id: str) -> dict:
    item = next((i for i in ITEMS if i["id"] == item_id), None)
    if item is None:
        raise KeyError(item_id)

    # The hero image is full-bleed (body padding 0); every control below it
    # lives in a padded column so margins match the feed screen.
    controls: list[dict] = [
        {
            "type": "card",
            "children": [
                {
                    "type": "row",
                    "style": {"spacing": 12},
                    "children": [
                        {
                            "type": "column",
                            "style": {"spacing": 4},
                            "children": [
                                {
                                    "type": "text",
                                    "text": item["title"],
                                    "style": {"font": "headline"},
                                },
                                {
                                    "type": "text",
                                    "text": item["subtitle"],
                                    "style": {"color": "secondary", "font": "caption"},
                                },
                            ],
                        },
                        {"type": "spacer"},
                        {
                            "type": "text",
                            "text": item["price"],
                            "style": {"font": "title", "weight": "bold", "color": "accent"},
                        },
                    ],
                }
            ],
        },
        {"type": "divider"},
        {
            "type": "card",
            "children": [
                {
                    "type": "column",
                    "style": {"spacing": 8},
                    "children": [
                        {"type": "text", "text": "Description", "style": {"font": "headline"}},
                        {
                            "type": "text",
                            "text": item["description"],
                            "style": {"color": "secondary", "font": "body"},
                        },
                    ],
                }
            ],
        },
    ]
    if "badge" in item:
        controls.append({"type": "badge", "text": item["badge"]})
    controls.append(
        {
            "type": "button",
            "label": "Reveal phone",
            "onTap": {
                "type": "request",
                "payload": {"kind": "reveal_phone", "itemId": item["id"]},
            },
        }
    )
    children: list[dict] = [
        {
            "type": "image",
            "imageUrl": item["image"],
            "style": {"height": 220, "cornerRadius": 0},
        },
        {
            "type": "column",
            "style": {"padding": 16, "spacing": 12},
            "children": controls,
        },
    ]
    return {
        "id": "item",
        "title": item["title"],
        "body": {"type": "column", "style": {"padding": 0, "spacing": 12}, "children": children},
    }


def build_feed_screen(category: str | None, experiment: bool = False) -> dict:
    if category is not None and category not in CATEGORIES:
        raise KeyError(category)

    card_builder = _compact_item_card if experiment else _item_card
    children: list[dict] = [
        {"type": "searchBar", "placeholder": "Search Caravan"},
        {
            "type": "row",
            "style": {"spacing": 8},
            "children": [_chip(c) for c in CATEGORIES],
        },
    ]
    if experiment:
        children.append(_promo_banner())
    children.extend(card_builder(item) for item in ITEMS if category in (None, item["category"]))
    return {
        "id": "feed",
        "title": "Caravan",
        "body": {
            "type": "column",
            "style": {"padding": 16, "spacing": 12},
            "children": children,
        },
    }
