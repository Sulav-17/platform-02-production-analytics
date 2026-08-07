with ranked_stations as (

    select
        station_id,
        station_name,
        utc_timestamp,

        row_number() over (
            partition by station_id
            order by utc_timestamp desc
        ) as station_rank

    from {{ ref('int_weather__hourly') }}

)

select
    station_id,
    station_name

from ranked_stations

where station_rank = 1
