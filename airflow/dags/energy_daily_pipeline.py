from datetime import timedelta

import pendulum
from airflow.sdk import dag, task

from ontario_energy_warehouse.orchestration import (
    cleanup_raw_files,
    download_ieso,
    download_weather,
    load_ieso,
    load_weather,
    prepare_raw_files,
)


DEFAULT_RETRIES = 2
DEFAULT_RETRY_DELAY = timedelta(minutes=2)


@dag(
    dag_id="energy_daily_pipeline",
    description="Daily Ontario energy and weather ingestion pipeline.",
    schedule="0 6 * * *",
    start_date=pendulum.datetime(2026, 8, 1, tz="UTC"),
    catchup=False,
    max_active_runs=1,
    tags=["energy", "production-analytics"],
)
def energy_daily_pipeline():
    @task(
        retries=DEFAULT_RETRIES,
        retry_delay=DEFAULT_RETRY_DELAY,
    )
    def prepare():
        prepare_raw_files()

    @task(
        retries=3,
        retry_delay=timedelta(minutes=5),
    )
    def fetch_ieso():
        return download_ieso()

    @task(
        retries=3,
        retry_delay=timedelta(minutes=5),
    )
    def fetch_weather():
        download_weather()

    @task(
        retries=DEFAULT_RETRIES,
        retry_delay=DEFAULT_RETRY_DELAY,
    )
    def store_ieso():
        return load_ieso()

    @task(
        retries=DEFAULT_RETRIES,
        retry_delay=DEFAULT_RETRY_DELAY,
    )
    def store_weather():
        return load_weather()

    @task
    def cleanup():
        cleanup_raw_files()

    staged = prepare()

    ieso_downloaded = fetch_ieso()
    weather_downloaded = fetch_weather()

    ieso_loaded = store_ieso()
    weather_loaded = store_weather()

    cleanup_task = cleanup()

    staged >> [ieso_downloaded, weather_downloaded]
    ieso_downloaded >> ieso_loaded
    weather_downloaded >> weather_loaded
    [ieso_loaded, weather_loaded] >> cleanup_task


energy_daily_pipeline()