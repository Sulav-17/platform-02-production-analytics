with source_data as (

    select *
    from {{ source('warehouse', 'weather_hourly') }}

)

select
    station_id,
    station_name,
    utc_timestamp,
    local_timestamp,
    cast(temperature_c as numeric(8, 2)) as temperature_c,
    cast(relative_humidity_pct as numeric(5, 2)) as relative_humidity_pct,
    cast(wind_speed_kmh as numeric(8, 2)) as wind_speed_kmh,
    cast(precipitation_mm as numeric(8, 2)) as precipitation_mm,
    weather_description,
    source_file,
    loaded_at as source_loaded_at

from source_data
