select
    md5(
        station_id
        || '|'
        || utc_timestamp::text
    ) as weather_observation_key,

    cast(
        to_char(weather_date, 'YYYYMMDD')
        as integer
    ) as date_key,

    station_id,

    weather_date,
    local_timestamp,
    utc_timestamp,

    temperature_c,
    relative_humidity_pct,
    wind_speed_kmh,
    precipitation_mm,
    weather_description,

    source_loaded_at

from {{ ref('int_weather__hourly') }}
