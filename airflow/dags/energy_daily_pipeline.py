from datetime import timedelta
from airflow.sdk.exceptions import AirflowFailException
from ontario_energy_warehouse.redshift_loader import sync_postgres_to_redshift
import pendulum
from airflow.sdk import Param, dag, get_current_context, task
from airflow.providers.standard.operators.bash import BashOperator

from ontario_energy_warehouse.failure_policy import (
    should_fail_first_attempt,
)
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
    params={
        "start_date": Param(
            None,
            type=["null", "string"],
            format="date",
            title="Weather start date",
            description=(
                "Optional backfill start date. "
                "Provide both dates or leave both blank."
            ),
        ),
        "end_date": Param(
            None,
            type=["null", "string"],
            format="date",
            title="Weather end date",
            description=(
                "Optional backfill end date. "
                "Provide both dates or leave both blank."
            ),
        ),
        "test_fail_weather_once": Param(
            False,
            type="boolean",
            title="Test one weather retry",
            description=(
                "Manual testing only. Intentionally fails the first "
                "fetch_weather attempt so Airflow retry behaviour can be verified."
            ),
        ),
        "test_force_weather_failure": Param(
            False,
            type="boolean",
            title="Test permanent weather failure",
            description=(
                "Manual testing only. Immediately fails fetch_weather "
                "without retrying."
            ),
        ),
    },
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
        context = get_current_context()
        params = context["params"]
        task_instance = context["ti"]

        if should_fail_first_attempt(
            enabled=params.get("test_force_weather_failure", False),
            try_number=task_instance.try_number,
        ):
            raise AirflowFailException(
                "Intentional permanent failure for Airflow recovery testing."
            )

        if should_fail_first_attempt(
            enabled=params.get("test_fail_weather_once", False),
            try_number=task_instance.try_number,
        ):
            raise RuntimeError(
                "Intentional first-attempt failure for Airflow retry testing."
            )

        download_weather(
            start_date=params.get("start_date"),
            end_date=params.get("end_date"),
        )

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

    @task(
        retries=DEFAULT_RETRIES,
        retry_delay=DEFAULT_RETRY_DELAY,
    )
    def redshift_sync():
        return sync_postgres_to_redshift()

    @task
    def cleanup():
        cleanup_raw_files()

    dbt_build_redshift = BashOperator(
        task_id="dbt_build_redshift",
        bash_command=(
            "dbt build "
            "--project-dir /opt/airflow/project/dbt "
            "--profiles-dir /opt/airflow/project/dbt "
            "--target redshift_dev"
        ),
        retries=DEFAULT_RETRIES,
        retry_delay=DEFAULT_RETRY_DELAY,
    )

    soda_redshift = BashOperator(
        task_id="soda_redshift",
        bash_command=(
            "set -e && "
            "soda contract verify "
            "--data-source /opt/airflow/project/soda/config/redshift.yml "
            "--contract /opt/airflow/project/soda/contracts/energy_demand_redshift.yml "
            "&& "
            "soda contract verify "
            "--data-source /opt/airflow/project/soda/config/redshift.yml "
            "--contract /opt/airflow/project/soda/contracts/weather_redshift.yml "
            "&& "
            "soda contract verify "
            "--data-source /opt/airflow/project/soda/config/redshift.yml "
            "--contract /opt/airflow/project/soda/contracts/pipeline_health_redshift.yml"
        ),
        retries=1,
        retry_delay=DEFAULT_RETRY_DELAY,
    )

    staged = prepare()

    ieso_downloaded = fetch_ieso()
    weather_downloaded = fetch_weather()

    ieso_loaded = store_ieso()
    weather_loaded = store_weather()

    redshift_synced = redshift_sync()
    cleanup_task = cleanup()

    staged >> [ieso_downloaded, weather_downloaded]
    ieso_downloaded >> ieso_loaded
    weather_downloaded >> weather_loaded
    [ieso_loaded, weather_loaded] >> cleanup_task
    [ieso_loaded, weather_loaded] >> redshift_synced
    redshift_synced >> dbt_build_redshift
    dbt_build_redshift >> soda_redshift


energy_daily_pipeline()