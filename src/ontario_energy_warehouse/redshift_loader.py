from __future__ import annotations

import os
import time
from datetime import datetime, timezone
from pathlib import Path

import boto3
import psycopg
from psycopg import sql


TABLES = (
    "energy_demand_hourly",
    "weather_hourly",
    "ingestion_runs",
)


def _postgres_dsn() -> str:
    return (
        f"host={os.environ['POSTGRES_HOST']} "
        f"port={os.environ['POSTGRES_PORT']} "
        f"dbname={os.environ['POSTGRES_DB']} "
        f"user={os.environ['POSTGRES_USER']} "
        f"password={os.environ['POSTGRES_PASSWORD']}"
    )


def _aws_session() -> boto3.Session:
    return boto3.Session(
        profile_name=os.environ.get("AWS_PROFILE"),
        region_name=os.environ.get("AWS_REGION", "ca-central-1"),
    )


def _wait_for_statement(client, statement_id: str) -> dict:
    while True:
        result = client.describe_statement(Id=statement_id)
        status = result["Status"]

        if status == "FINISHED":
            return result

        if status in {"FAILED", "ABORTED"}:
            raise RuntimeError(
                f"Redshift statement {statement_id} {status}: "
                f"{result.get('Error')}"
            )

        time.sleep(2)


def export_postgres_tables(output_dir: Path) -> dict[str, Path]:
    output_dir.mkdir(parents=True, exist_ok=True)

    exported: dict[str, Path] = {}

    with psycopg.connect(_postgres_dsn()) as conn:
        with conn.cursor() as cur:
            for table in TABLES:
                path = output_dir / f"{table}.csv"

                copy_sql = sql.SQL(
                    "COPY {}.{} TO STDOUT "
                    "WITH (FORMAT CSV, HEADER TRUE)"
                ).format(
                    sql.Identifier("public"),
                    sql.Identifier(table),
                )

                with path.open("wb") as file:
                    with cur.copy(copy_sql) as copy:
                        for data in copy:
                            file.write(data)

                exported[table] = path

    return exported


def upload_to_s3(
    files: dict[str, Path],
    bucket: str,
    prefix: str,
) -> dict[str, str]:
    s3 = _aws_session().client("s3")

    locations: dict[str, str] = {}

    for table, path in files.items():
        key = f"{prefix}/{path.name}"

        s3.upload_file(
            str(path),
            bucket,
            key,
        )

        locations[table] = f"s3://{bucket}/{key}"

    return locations


def _copy_sql(table: str, s3_uri: str, *, noload: bool) -> str:
    statement = f"""
COPY public.{table}
FROM '{s3_uri}'
IAM_ROLE default
CSV
IGNOREHEADER 1
EMPTYASNULL
DATEFORMAT 'auto'
TIMEFORMAT 'auto'
""".strip()

    if noload:
        statement += "\nNOLOAD"

    return statement


def validate_redshift_files(locations: dict[str, str]) -> None:
    redshift = _aws_session().client("redshift-data")

    statements = [
        _copy_sql(table, locations[table], noload=True)
        for table in TABLES
    ]

    response = redshift.batch_execute_statement(
        WorkgroupName=os.environ["REDSHIFT_WORKGROUP"],
        Database=os.environ["REDSHIFT_DATABASE"],
        Sqls=statements,
    )

    _wait_for_statement(redshift, response["Id"])


def load_redshift(locations: dict[str, str]) -> None:
    redshift = _aws_session().client("redshift-data")

    statements: list[str] = []

    for table in TABLES:
        statements.extend(
            [
                f"DELETE FROM public.{table}",
                _copy_sql(
                    table,
                    locations[table],
                    noload=False,
                ),
            ]
        )

    response = redshift.batch_execute_statement(
        WorkgroupName=os.environ["REDSHIFT_WORKGROUP"],
        Database=os.environ["REDSHIFT_DATABASE"],
        Sqls=statements,
    )

    _wait_for_statement(redshift, response["Id"])


def sync_postgres_to_redshift() -> str:
    bucket = os.environ["REDSHIFT_STAGE_BUCKET"]

    load_id = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S")
    prefix = f"postgres-snapshot/{load_id}"

    output_dir = Path("/tmp/platform-02-redshift") / load_id

    files = export_postgres_tables(output_dir)

    locations = upload_to_s3(
        files,
        bucket,
        prefix,
    )

    validate_redshift_files(locations)
    load_redshift(locations)

    return prefix