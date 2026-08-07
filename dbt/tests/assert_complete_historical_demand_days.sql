select
    demand_date,
    count(*) as hour_count

from {{ ref('fct_energy_demand_hourly') }}

where demand_date < (
    select max(demand_date)
    from {{ ref('fct_energy_demand_hourly') }}
)

group by demand_date

having count(*) <> 24
