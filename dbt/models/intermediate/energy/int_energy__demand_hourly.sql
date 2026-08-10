with demand as (

    select *
    from {{ ref('stg_ieso__energy_demand_hourly') }}

)

select
    demand_date,

    hour_ending,

    {{ portable_dateadd(
        'hour',
        'hour_ending - 1',
        'demand_date::timestamp'
    ) }} as demand_hour_start_local,

    {{ portable_dateadd(
        'hour',
        'hour_ending',
        'demand_date::timestamp'
    ) }} as demand_hour_ending_local,

    market_demand_mw,
    ontario_demand_mw,

    market_demand_mw - ontario_demand_mw
        as market_ontario_difference_mw,

    source_file,
    source_loaded_at

from demand