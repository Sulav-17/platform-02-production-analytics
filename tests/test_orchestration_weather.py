from datetime import date

import pytest

from ontario_energy_warehouse import orchestration


def test_download_weather_passes_explicit_range(
    monkeypatch,
):
    received = {}

    def fake_backfill(
        *,
        start_date=None,
        end_date=None,
    ):
        received["start_date"] = start_date
        received["end_date"] = end_date

    monkeypatch.setattr(
        orchestration,
        "download_weather_backfill",
        fake_backfill,
    )

    orchestration.download_weather(
        start_date="2026-07-01",
        end_date="2026-07-03",
    )

    assert received == {
        "start_date": date(2026, 7, 1),
        "end_date": date(2026, 7, 3),
    }


def test_download_weather_without_dates_uses_defaults(
    monkeypatch,
):
    received = {}

    def fake_backfill(
        *,
        start_date=None,
        end_date=None,
    ):
        received["start_date"] = start_date
        received["end_date"] = end_date

    monkeypatch.setattr(
        orchestration,
        "download_weather_backfill",
        fake_backfill,
    )

    orchestration.download_weather()

    assert received == {
        "start_date": None,
        "end_date": None,
    }


def test_download_weather_requires_both_dates():
    with pytest.raises(
        ValueError,
        match="Both weather start_date and end_date",
    ):
        orchestration.download_weather(
            start_date="2026-07-01",
        )


def test_download_weather_rejects_reversed_range():
    with pytest.raises(
        ValueError,
        match="end_date cannot be earlier than start_date",
    ):
        orchestration.download_weather(
            start_date="2026-07-03",
            end_date="2026-07-01",
        )
