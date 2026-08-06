import pytest

from ontario_energy_warehouse.failure_policy import (
    should_fail_first_attempt,
)


@pytest.mark.parametrize(
    ("enabled", "try_number", "expected"),
    [
        (False, 1, False),
        (False, 2, False),
        (True, 1, True),
        (True, 2, False),
        (True, 3, False),
    ],
)
def test_should_fail_first_attempt(
    enabled: bool,
    try_number: int,
    expected: bool,
) -> None:
    result = should_fail_first_attempt(
        enabled=enabled,
        try_number=try_number,
    )

    assert result is expected


@pytest.mark.parametrize("try_number", [0, -1])
def test_should_reject_invalid_try_number(
    try_number: int,
) -> None:
    with pytest.raises(
        ValueError,
        match="try_number must be at least 1",
    ):
        should_fail_first_attempt(
            enabled=True,
            try_number=try_number,
        )