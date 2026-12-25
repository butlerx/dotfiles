"""Small first-party fixture for Python lint/type-checker validation."""


def add(left: int, right: int) -> int:
    return left + right


result: int = add(1, 2)
