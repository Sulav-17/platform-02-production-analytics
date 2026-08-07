select *

from {{ ref('fct_energy_demand_hourly') }}

where
    hour_ending not between 1 and 24
    or demand_hour_ending_local
        <= demand_hour_start_local
