from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, StrictBool

from app import experiments
from app.actions import handle_action
from app.screens import build_feed_screen, build_item_screen

app = FastAPI(title="Caravan")


def reset_state() -> None:
    """Reset in-memory demo state between tests."""
    experiments.reset()


@app.get("/health")
def health() -> dict:
    return {"status": "ok"}


@app.get("/screens/feed")
def feed(category: str | None = None) -> dict:
    try:
        return build_feed_screen(category, experiment=experiments.enabled())
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=f"unknown category: {exc.args[0]}") from None


@app.get("/screens/item")
def item(id: str) -> dict:
    try:
        return build_item_screen(id)
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=f"unknown item: {exc.args[0]}") from None


@app.post("/actions")
def actions(payload: dict) -> dict:
    try:
        return handle_action(payload)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from None
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=f"unknown item: {exc.args[0]}") from None


@app.get("/admin/experiment")
def get_experiment() -> dict:
    return {"enabled": experiments.enabled()}


class ExperimentUpdate(BaseModel):
    enabled: StrictBool


@app.post("/admin/experiment")
def set_experiment(payload: ExperimentUpdate) -> dict:
    return {"enabled": experiments.set_enabled(payload.enabled)}
