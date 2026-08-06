def should_fail_first_attempt(
    enabled: bool,
    try_number: int,
) -> bool:
    """Return True only for an enabled first-attempt failure test."""

    if try_number < 1:
        raise ValueError("try_number must be at least 1.")

    return enabled and try_number == 1