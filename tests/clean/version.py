"""Fixture that is clean on modern Python but not on Python 3.8."""


def parse_port(value: str) -> int | None:
    """Return the parsed port number, or None when the value is empty."""
    if not value:
        return None
    return int(value)
