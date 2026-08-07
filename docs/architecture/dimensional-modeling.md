# Dimensional Modelling and Analytics Marts

## Purpose

This milestone turns the cleaned PostgreSQL data into an analytics-ready
warehouse structure using dbt.

## Architecture

```text
PostgreSQL source tables
        |
        v
dbt staging
        |
        v
dbt intermediate
        |
        v
dimensions + facts
        |
        v
analytics marts
```

## Intermediate models

### `int_energy__demand_hourly`

Prepares IESO electricity demand for analytical modelling.

It converts `demand_date` and `hour_ending` into local hour-start and
hour-ending timestamps.

IESO hour-ending values are kept as local timestamps rather than being
artificially converted to UTC.

### `int_weather__hourly`

Prepares ECCC hourly weather observations and derives the local weather date.

### `int_ops__ingestion_run_health`

Prepares ingestion history for operational monitoring and calculates
run duration and load-change ratio.

## Dimensions

### `dim_date`

Calendar dimension containing:

- Date key
- Calendar date
- Year
- Quarter
- Month
- Week
- Day of week
- Day and month names
- Weekend flag

### `dim_weather_station`

Contains one current descriptive row per weather station.

## Fact tables

### `fct_energy_demand_hourly`

Grain:

One row per IESO demand date and hour ending.

Measures include:

- Ontario demand
- Market demand
- Difference between market and Ontario demand

### `fct_weather_hourly`

Grain:

One row per station and UTC weather observation.

Measures include:

- Temperature
- Relative humidity
- Wind speed
- Precipitation

## Analytics marts

### `mart_daily_energy_weather`

Combines electricity and weather at the daily grain.

This avoids making an unsafe hourly UTC conversion for IESO hour-ending data.

It supports questions such as:

- How does temperature relate to electricity demand?
- Are weekends different from weekdays?
- What days had the highest electricity demand?
- How does precipitation relate to demand?

### `mart_pipeline_health`

Returns the latest ingestion state for each source pipeline.

## Data modelling approach

The warehouse follows a dimensional design:

```text
dimensions
    |
    v
fact tables
    |
    v
reporting marts
```

Dimensions describe entities such as dates and stations.

Facts represent measurable events such as hourly electricity demand and
hourly weather observations.

Marts combine those models into structures intended for direct analytical use.

## Testing

Tests validate:

- Primary model grain
- Unique dimension keys
- Fact-to-dimension relationships
- Valid hour-ending values
- Positive demand values
- Complete historical demand days
- Weather observation uniqueness
- Pipeline status consistency

## Current limitation

IESO demand uses local Hour Ending values while weather contains explicit
local and UTC timestamps.

The current energy-weather mart therefore joins the datasets at the daily
grain instead of assuming an hourly UTC mapping.

A future model can introduce explicit timezone and daylight-saving handling
if hourly cross-source analysis becomes necessary.

## AWS cost

This milestone runs entirely with local PostgreSQL, Docker and dbt.

Additional AWS cost: $0
