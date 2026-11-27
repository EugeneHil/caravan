from fastapi import FastAPI, HTTPException

from app.screens import build_feed_screen

app = FastAPI(title="Caravan")


def reset_state() -> None:
    """Reset in-memory demo state between tests."""


@app.get("/health")
def health() -> dict:
    return {"status": "ok"}


@app.get("/screens/feed")
def feed(category: str | None = None) -> dict:
    try:
        return build_feed_screen(category)
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=f"unknown category: {exc.args[0]}") from None
