# dbt Transformation Foundation

## Purpose

dbt transforms the cleaned PostgreSQL source tables into documented,
tested, analytics-ready models.

The ingestion pipeline remains responsible for:

- Downloading source data
- Saving permanent raw files in Amazon S3
- Validating incoming records
- Loading clean rows into PostgreSQL
- Recording ingestion history

dbt is responsible for:

- Declaring source tables
- Standardizing columns and data types
- Applying transformation tests
- Producing reusable analytical models
- Generating lineage and documentation

## Current architecture

```text
IESO and ECCC
      |
      v
Airflow ingestion
      |
      v
PostgreSQL public schema
      |
      v
dbt staging models
      |
      v
Future intermediate and mart models
```

## PostgreSQL sources

- `public.energy_demand_hourly`
- `public.weather_hourly`
- `public.ingestion_runs`

dbt does not modify these source tables.

## dbt layers

### Staging

Schema: `analytics_staging`

Models:

- `stg_ieso__energy_demand_hourly`
- `stg_eccc__weather_hourly`
- `stg_ops__ingestion_runs`

Staging models perform light cleaning, data-type standardization and
column naming. They do not contain complex business logic.

### Intermediate

Schema: `analytics_intermediate`

Purpose:

- Reusable transformations
- Timestamp preparation
- Energy and weather alignment
- Operational health calculations

Intermediate models will be added after the staging foundation is stable.

### Marts

Schema: `analytics_marts`

Purpose:

- Dimensions
- Fact tables
- Reporting-ready analytical models

Mart models will be added during the dimensional-modelling milestone.

## Naming conventions

```text
stg_<source>__<entity>
int_<domain>__<purpose>
dim_<entity>
fct_<business_process>
mart_<business_question>
```

Columns use snake_case and measurement suffixes such as:

- `_mw`
- `_c`
- `_pct`
- `_kmh`
- `_mm`
- `_date`
- `_at`

## Tests

The foundation includes tests for:

- Required values
- Unique ingestion-run IDs
- Valid ingestion statuses
- Unique energy date and hour combinations
- Unique weather station and timestamp combinations
- Positive electricity-demand values
- Valid humidity ranges
- Non-negative wind and precipitation values
- Consistent ingestion-run timestamps and statuses

A dbt data test succeeds when its SQL query returns zero invalid rows.

## Airflow integration

The Airflow DAG runs `dbt build` after both ingestion branches succeed.

```text
store_ieso -------\
                   +--> dbt_build
store_weather ----/
```

`dbt build` creates the models and runs their tests.

The cleanup task is independent from the dbt task. Therefore:

- Temporary ingestion files can still be cleaned after successful loading
- A dbt failure does not require data to be downloaded again
- Only the `dbt_build` task can be selectively rerun
- Existing source data remains unchanged after a dbt failure

## Local commands

```powershell
dbt debug --project-dir dbt --profiles-dir dbt
dbt build --project-dir dbt --profiles-dir dbt
dbt docs generate --project-dir dbt --profiles-dir dbt
```
