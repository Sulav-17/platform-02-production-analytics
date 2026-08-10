# Data Quality and Monitoring

## Purpose

This milestone adds an independent data-quality gate after dbt transformations.

The pipeline now checks not only whether tasks completed successfully,
but whether the resulting analytical data is valid and recent.

## Pipeline flow

```text
Source data
    |
    v
Airflow ingestion
    |
    v
PostgreSQL
    |
    v
dbt transformations
    |
    v
Soda quality contracts
    |
    v
Trusted analytics data
```

## Why both dbt and Soda are used

dbt validates transformation logic and model relationships.

Soda provides an independent quality layer that validates the actual
finished analytical datasets.

Airflow answers:

Did the task run?

dbt answers:

Did the transformation build correctly?

Soda answers:

Can we trust the resulting data?

## Contracts

### Energy demand

Checks include:

- Required keys and dates
- Valid Hour Ending values
- Positive market demand
- Positive Ontario demand

### Weather

Checks include:

- Required station and timestamp fields
- Humidity between 0 and 100 percent
- Non-negative wind speed
- Non-negative precipitation

### Pipeline health

Checks include:

- Exactly two source pipelines
- Latest pipeline status is completed
- Required completion timestamps
- Recent IESO ingestion
- Recent weather ingestion

The freshness threshold is 36 hours because the ingestion pipeline runs daily.

## Airflow integration

The quality task runs only after dbt succeeds.

```text
store_ieso -------\
                   -> dbt_build -> soda_quality
store_weather ----/
```

Cleanup remains independent.

If Soda fails, ingestion and transformation do not need to run again.
The soda_quality task can be selectively rerun after the problem is fixed.

## Failure test

A controlled failure test temporarily changed the expected pipeline-health
row count from 2 to 999.

Expected result:

- Soda contract failed
- Airflow marked soda_quality failed
- Upstream tasks stayed successful

The correct rule was restored and only soda_quality was rerun.

Expected recovery:

- Soda contracts passed
- No ingestion tasks reran
- No dbt transformation reran

This proves the quality gate can detect and recover from data-quality failures
independently.

## Current monitoring

The platform currently monitors:

- Data validity
- Missing values
- Numeric ranges
- Pipeline status
- Pipeline freshness
- Latest ingestion completion time

Failures are visible directly in Airflow task state and logs.

## Current limitations

There are not yet external notifications such as Slack, email or PagerDuty.

Soda Cloud is not used.

The quality system currently runs locally against PostgreSQL.

## AWS cost

Additional AWS cost: $0

Soda Cloud cost: $0
