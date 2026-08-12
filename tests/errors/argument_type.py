"""Fixture whose only diagnostic is an error."""


def repeat(text: str, times: int) -> str:
    """Return the supplied text repeated the requested number of times."""
    return text * times


RESULT: str = repeat("ha", "3")
