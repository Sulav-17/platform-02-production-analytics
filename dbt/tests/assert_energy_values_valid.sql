select *

from {{ ref('stg_ieso__energy_demand_hourly') }}

where
    hour_ending not between 1 and 24
    or market_demand_mw <= 0
    or ontario_demand_mw <= 0
