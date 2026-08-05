from datetime import date

import pytest

from ontario_energy_warehouse import download_weather


def test_backfill_uses_requested_date_range(monkeypatch):
    downloaded_ranges = []

    def fake_download(start_date, end_date):
        downloaded_ranges.append((start_date, end_date))

    monkeypatch.setattr(
        download_weather,
        "download_weather_month",
        fake_download,
    )

    download_weather.download_weather_backfill(
        start_date=date(2026, 1, 30),
        end_date=date(2026, 2, 2),
    )

    assert downloaded_ranges == [
        (date(2026, 1, 30), date(2026, 1, 31)),
        (date(2026, 2, 1), date(2026, 2, 2)),
    ]


def test_backfill_rejects_invalid_date_range():
    with pytest.raises(
        ValueError,
        match="cannot be before start date",
    ):
        download_weather.download_weather_backfill(
            start_date=date(2026, 7, 3),
            end_date=date(2026, 7, 1),
        )