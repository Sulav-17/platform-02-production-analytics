select
    station_id,
    utc_timestamp,
    count(*) as row_count

from {{ ref('stg_eccc__weather_hourly') }}

group by
    station_id,
    utc_timestamp

having count(*) > 1
