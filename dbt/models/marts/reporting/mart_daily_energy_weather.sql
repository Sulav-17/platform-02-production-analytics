with energy_daily as (

    select
        demand_date as date_day,

        round(avg(ontario_demand_mw), 2)
            as avg_ontario_demand_mw,

        max(ontario_demand_mw)
            as peak_ontario_demand_mw,

        min(ontario_demand_mw)
            as minimum_ontario_demand_mw,

        round(avg(market_demand_mw), 2)
            as avg_market_demand_mw,

        max(market_demand_mw)
            as peak_market_demand_mw,

        count(*) as demand_hours

    from {{ ref('fct_energy_demand_hourly') }}

    group by demand_date

),

weather_daily as (

    select
        weather_date as date_day,

        round(avg(temperature_c), 2)
            as avg_temperature_c,

        max(temperature_c)
            as max_temperature_c,

        min(temperature_c)
            as min_temperature_c,

        round(avg(relative_humidity_pct), 2)
            as avg_relative_humidity_pct,

        round(avg(wind_speed_kmh), 2)
            as avg_wind_speed_kmh,

        sum(coalesce(precipitation_mm, 0))
            as total_precipitation_mm,

        count(*) as weather_hours

    from {{ ref('fct_weather_hourly') }}

    group by weather_date

)

select
    d.date_key,
    d.date_day,

    d.year,
    d.quarter,
    d.month,
    d.day_of_week,
    d.day_name,
    d.is_weekend,

    e.avg_ontario_demand_mw,
    e.peak_ontario_demand_mw,
    e.minimum_ontario_demand_mw,

    e.avg_market_demand_mw,
    e.peak_market_demand_mw,

    e.demand_hours,

    w.avg_temperature_c,
    w.max_temperature_c,
    w.min_temperature_c,

    w.avg_relative_humidity_pct,
    w.avg_wind_speed_kmh,
    w.total_precipitation_mm,

    w.weather_hours

from {{ ref('dim_date') }} d

left join energy_daily e
    on d.date_day = e.date_day

left join weather_daily w
    on d.date_day = w.date_day
