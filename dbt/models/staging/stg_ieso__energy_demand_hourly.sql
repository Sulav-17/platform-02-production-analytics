with source_data as (

    select *
    from {{ source('warehouse', 'energy_demand_hourly') }}

)

select
    demand_date,
    hour_ending,
    cast(market_demand_mw as numeric(12, 2)) as market_demand_mw,
    cast(ontario_demand_mw as numeric(12, 2)) as ontario_demand_mw,
    source_file,
    loaded_at as source_loaded_at

from source_data
