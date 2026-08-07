select
    md5(
        demand_date::text
        || '|'
        || hour_ending::text
    ) as energy_demand_key,

    cast(
        to_char(demand_date, 'YYYYMMDD')
        as integer
    ) as date_key,

    demand_date,
    hour_ending,

    demand_hour_start_local,
    demand_hour_ending_local,

    market_demand_mw,
    ontario_demand_mw,
    market_ontario_difference_mw,

    source_loaded_at

from {{ ref('int_energy__demand_hourly') }}
