with weather as (

    select *
    from {{ ref('stg_eccc__weather_hourly') }}

)

select
    station_id,
    station_name,

    local_timestamp::date as weather_date,

    local_timestamp,
    utc_timestamp,

    temperature_c,
    relative_humidity_pct,
    wind_speed_kmh,
    precipitation_mm,
    weather_description,

    source_file,
    source_loaded_at

from weather
