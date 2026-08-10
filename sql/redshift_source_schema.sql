CREATE TABLE IF NOT EXISTS public.energy_demand_hourly (
    demand_date DATE NOT NULL,
    hour_ending SMALLINT NOT NULL,
    market_demand_mw NUMERIC(12, 2) NOT NULL,
    ontario_demand_mw NUMERIC(12, 2) NOT NULL,
    source_file VARCHAR(1024) NOT NULL,
    loaded_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (demand_date, hour_ending)
)
SORTKEY (demand_date);

CREATE TABLE IF NOT EXISTS public.weather_hourly (
    station_id VARCHAR(64) NOT NULL,
    station_name VARCHAR(256) NOT NULL,
    utc_timestamp TIMESTAMPTZ NOT NULL,
    local_timestamp TIMESTAMP NOT NULL,
    temperature_c NUMERIC(8, 2),
    relative_humidity_pct NUMERIC(5, 2),
    wind_speed_kmh NUMERIC(8, 2),
    precipitation_mm NUMERIC(8, 2),
    weather_description VARCHAR(1024),
    source_file VARCHAR(1024) NOT NULL,
    loaded_at TIMESTAMPTZ NOT NULL,
    PRIMARY KEY (station_id, utc_timestamp)
)
SORTKEY (utc_timestamp);

CREATE TABLE IF NOT EXISTS public.ingestion_runs (
    id BIGINT NOT NULL,
    source_name VARCHAR(100) NOT NULL,
    started_at TIMESTAMPTZ NOT NULL,
    completed_at TIMESTAMPTZ,
    status VARCHAR(50) NOT NULL,
    source_file VARCHAR(1024),
    content_hash CHAR(64),
    rows_received INTEGER NOT NULL,
    rows_loaded INTEGER NOT NULL,
    error_message VARCHAR(65535),
    PRIMARY KEY (id)
)
SORTKEY (started_at);