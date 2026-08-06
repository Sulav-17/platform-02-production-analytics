# Airflow Operations and Recovery Runbook

## Purpose

This runbook explains how to operate and recover the
`energy_daily_pipeline` Airflow DAG.

The pipeline downloads Ontario electricity demand and Toronto weather
data, stores permanent raw files in Amazon S3, loads validated records
into PostgreSQL, and removes temporary staging files after successful
completion.

## DAG information

- DAG ID: `energy_daily_pipeline`
- Schedule: `0 6 * * *`
- Catchup: disabled
- Maximum active runs: 1
- Airflow UI: `http://localhost:8080`

Task flow:

```text
prepare
├── fetch_ieso → store_ieso ─────┐
└── fetch_weather → store_weather ┤
                                  ↓
                               cleanup
```

## Start the platform

Start the analytics PostgreSQL database:

```powershell
docker compose up -d
```

Start Airflow:

```powershell
docker compose `
    --env-file .env.airflow `
    -f compose.airflow.yaml `
    up -d
```

Check service health:

```powershell
docker compose ps

docker compose `
    --env-file .env.airflow `
    -f compose.airflow.yaml `
    ps
```

## Verify DAG health

Check for DAG import errors:

```powershell
docker compose `
    --env-file .env.airflow `
    -f compose.airflow.yaml `
    exec airflow-scheduler `
    airflow dags list-import-errors
```

Expected result:

```text
No import errors
```

Check scheduler logs:

```powershell
docker compose `
    --env-file .env.airflow `
    -f compose.airflow.yaml `
    logs --tail=200 airflow-scheduler
```

Check worker logs:

```powershell
docker compose `
    --env-file .env.airflow `
    -f compose.airflow.yaml `
    logs --tail=200 airflow-worker
```

## Normal automatic retry

Temporary download failures are retried automatically.

Expected task state:

```text
running
→ up_for_retry
→ scheduled
→ running
→ success
```

When a task is `up_for_retry`:

1. Do not clear the task immediately.
2. Wait for the configured retry delay.
3. Inspect the task log.
4. Confirm that Airflow starts the next attempt automatically.

The weather and IESO download tasks have three retries.

## Permanent task failure

A permanent failure may be caused by:

- invalid configuration
- invalid AWS credentials
- unavailable PostgreSQL
- invalid source data
- missing environment variables
- application code errors

Expected behaviour when `fetch_weather` fails permanently:

```text
prepare:        success
fetch_ieso:     success
store_ieso:     success
fetch_weather:  failed
store_weather:  upstream_failed
cleanup:        upstream_failed
DAG run:        failed
```

The successful IESO branch does not need to be rerun.

## Recovery procedure

### 1. Inspect the failed task

Open the failed DAG run in the Airflow UI.

Select the failed task and inspect its logs.

Identify and correct the underlying problem before clearing the task.

### 2. Confirm staging files remain

Run:

```powershell
$stagedFiles = Get-ChildItem `
    .\data\staging\raw `
    -Recurse `
    -File `
    -ErrorAction SilentlyContinue

[PSCustomObject]@{
    FileCount = $stagedFiles.Count
    SizeMB = [math]::Round(
        (($stagedFiles | Measure-Object Length -Sum).Sum / 1MB),
        2
    )
}
```

A failed run intentionally preserves staging files for investigation and
recovery.

Do not delete these files before investigating the failure.

### 3. Clear only the failed branch

In the Airflow UI:

1. Select the failed task.
2. Choose **Clear**.
3. Enable **Downstream**.
4. Do not select **Upstream**, **Past**, or **Future**.
5. Confirm the clear operation.

For a failed weather branch, this should rerun:

```text
fetch_weather
store_weather
cleanup
```

It should not rerun:

```text
prepare
fetch_ieso
store_ieso
```

### 4. Confirm recovery

Expected final state:

```text
fetch_weather:  success
store_weather:  success
cleanup:        success
DAG run:        success
```

Confirm staging was removed:

```powershell
Test-Path .\data\staging\raw
```

Expected:

```text
False
```

## Cleanup policy

Cleanup uses the default successful-upstream behaviour.

The cleanup task runs only after both database-loading branches succeed.

Policy:

```text
Successful run → remove temporary staging
Failed run     → preserve temporary staging
Recovered run  → remove temporary staging
Next full run  → rebuild staging from permanent S3 files
```

Cleanup does not use an `all_done` trigger rule because deleting staging
after a failure would remove useful diagnostic and recovery files.

Amazon S3 remains the permanent raw-data store.

## Manual weather backfill

Trigger the DAG through the Airflow UI with:

```json
{
  "start_date": "2026-07-01",
  "end_date": "2026-07-03",
  "test_fail_weather_once": false,
  "test_force_weather_failure": false
}
```

Both dates must be supplied together.

Invalid example:

```json
{
  "start_date": "2026-07-01",
  "end_date": null
}
```

The end date cannot be earlier than the start date.

## Check database results

Connect to PostgreSQL:

```powershell
docker exec -it production-analytics-postgres `
    psql -U energy_user -d ontario_energy
```

Check counts:

```sql
SELECT
    (SELECT COUNT(*) FROM energy_demand_hourly) AS energy_rows,
    (SELECT COUNT(*) FROM weather_hourly) AS weather_rows,
    (SELECT COUNT(*) FROM ingestion_runs) AS ingestion_runs;
```

Exit:

```text
\q
```

Rerunning the same source range must not duplicate hourly energy or
weather records.

The `ingestion_runs` count may increase because each ingestion attempt
is recorded separately.

## Rebuild Airflow after package changes

Changes inside `src/` require rebuilding the Airflow image:

```powershell
docker compose `
    --env-file .env.airflow `
    -f compose.airflow.yaml `
    up -d --build --force-recreate
```

Changes to the mounted DAG file normally reload automatically.

After rebuilding, verify:

```powershell
docker compose `
    --env-file .env.airflow `
    -f compose.airflow.yaml `
    ps
```

Check Python dependency health:

```powershell
docker compose `
    --env-file .env.airflow `
    -f compose.airflow.yaml `
    exec airflow-worker `
    python -m pip check
```

Do not use plain `pip check` inside the Airflow container.

## Restart unhealthy Airflow services

Restart the scheduler and worker:

```powershell
docker compose `
    --env-file .env.airflow `
    -f compose.airflow.yaml `
    restart airflow-scheduler airflow-worker
```

Then check service health again.

Restarting containers does not delete:

- Airflow metadata
- PostgreSQL analytical data
- permanent S3 raw files
- mounted local logs

## Important safety rules

- Do not delete permanent S3 raw files during recovery.
- Do not clear successful upstream tasks unless necessary.
- Do not rerun the whole DAG when only one branch failed.
- Do not manually insert replacement database rows.
- Do not delete staging files before inspecting a failure.
- Do not enable test failure parameters for scheduled production runs.
- Confirm both backfill dates before triggering a historical run.

## Verified failure scenarios

The following behaviours were manually validated:

1. A temporary weather failure entered `up_for_retry`.
2. Airflow retried the task automatically.
3. The second attempt succeeded.
4. A permanent weather failure stopped the weather branch.
5. The independent IESO branch completed successfully.
6. Cleanup did not run after the permanent failure.
7. Failed-run staging files were preserved.
8. Only the failed weather task and downstream tasks were cleared.
9. Successful IESO tasks were not rerun.
10. The recovered DAG completed successfully.
11. Cleanup removed staging after recovery.
12. Automated failure-policy tests passed.