with bounds as (

    select
        min(model_date) as min_date,
        max(model_date) as max_date

    from (

        select demand_date as model_date
        from {{ ref('int_energy__demand_hourly') }}

        union all

        select weather_date as model_date
        from {{ ref('int_weather__hourly') }}

    ) dates

),

calendar as (

    select
        generate_series(
            min_date::timestamp,
            max_date::timestamp,
            interval '1 day'
        )::date as date_day

    from bounds

)

select
    cast(to_char(date_day, 'YYYYMMDD') as integer) as date_key,

    date_day,

    extract(year from date_day)::integer as year,
    extract(quarter from date_day)::integer as quarter,
    extract(month from date_day)::integer as month,
    extract(day from date_day)::integer as day_of_month,

    extract(isodow from date_day)::integer as day_of_week,

    trim(to_char(date_day, 'Day')) as day_name,
    trim(to_char(date_day, 'Month')) as month_name,

    extract(week from date_day)::integer as week_of_year,

    case
        when extract(isodow from date_day) in (6, 7)
            then true
        else false
    end as is_weekend

from calendar
