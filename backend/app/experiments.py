"""In-memory experiment flag: the demo's "change the UI without a release" switch."""

_enabled = False


def enabled() -> bool:
    return _enabled


def set_enabled(value: bool) -> bool:
    global _enabled
    _enabled = bool(value)
    return _enabled


def reset() -> None:
    global _enabled
    _enabled = False
