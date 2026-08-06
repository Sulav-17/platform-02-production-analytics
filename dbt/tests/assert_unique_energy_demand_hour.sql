select
    demand_date,
    hour_ending,
    count(*) as row_count

from {{ ref('stg_ieso__energy_demand_hourly') }}

group by
    demand_date,
    hour_ending

having count(*) > 1
