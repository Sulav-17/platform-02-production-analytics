from datetime import date

from ontario_energy_warehouse.download_ieso import download_ieso_file
from ontario_energy_warehouse.download_weather import (
    download_weather_backfill,
)
from ontario_energy_warehouse.load_ieso import load_ieso_data
from ontario_energy_warehouse.load_weather import load_weather_data
from ontario_energy_warehouse.raw_storage import (
    cleanup_staging_raw_files,
    using_s3_raw_storage,
)
from ontario_energy_warehouse.s3_storage import (
    stage_raw_files_from_s3,
)


def prepare_raw_files() -> None:
    """Restore existing raw files from S3 into temporary staging."""

    if not using_s3_raw_storage():
        print("S3 raw storage is disabled. Nothing to stage.")
        return

    stage_raw_files_from_s3()
    print("Existing S3 raw files staged successfully.")


def download_ieso() -> str:
    """Download the latest IESO source file and return its path."""

    file_path = download_ieso_file()
    print(f"IESO file ready: {file_path}")

    return str(file_path)


def download_weather(
    start_date: str | None = None,
    end_date: str | None = None,
) -> None:
    """Download weather incrementally or for an explicit range."""

    resolved_start = start_date or None
    resolved_end = end_date or None

    if (resolved_start is None) != (resolved_end is None):
        raise ValueError(
            "Both weather start_date and end_date must be provided together."
        )

    parsed_start = (
        date.fromisoformat(resolved_start)
        if resolved_start
        else None
    )
    parsed_end = (
        date.fromisoformat(resolved_end)
        if resolved_end
        else None
    )

    if (
        parsed_start is not None
        and parsed_end is not None
        and parsed_end < parsed_start
    ):
        raise ValueError(
            "Weather end_date cannot be earlier than start_date."
        )

    download_weather_backfill(
        start_date=parsed_start,
        end_date=parsed_end,
    )

    print("Weather download completed.")


def load_ieso() -> dict[str, int]:
    """Validate and load IESO data."""

    received, changed = load_ieso_data()

    result = {
        "received": received,
        "inserted_or_updated": changed,
    }

    print(f"IESO load result: {result}")

    return result


def load_weather() -> dict[str, int]:
    """Validate and load weather data."""

    received, changed = load_weather_data()

    result = {
        "received": received,
        "inserted_or_updated": changed,
    }

    print(f"Weather load result: {result}")

    return result


def cleanup_raw_files() -> None:
    """Remove temporary staging files after a successful run."""

    cleanup_staging_raw_files()