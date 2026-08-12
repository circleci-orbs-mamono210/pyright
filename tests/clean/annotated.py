"""Fixture that pyright accepts with the default parameters."""


def build_greeting(name: str, punctuation: str = "!") -> str:
    """Return a greeting built from the supplied name and punctuation."""
    return f"Hello, {name}{punctuation}"


GREETINGS: list[str] = [build_greeting("world"), build_greeting("pyright", "?")]
