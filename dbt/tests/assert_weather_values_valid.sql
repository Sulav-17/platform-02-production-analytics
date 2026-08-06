select *

from {{ ref('stg_eccc__weather_hourly') }}

where
    relative_humidity_pct < 0
    or relative_humidity_pct > 100
    or wind_speed_kmh < 0
    or precipitation_mm < 0
