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

numbers as (

    {{ dbt.generate_series(10000) }}

),

calendar as (

    select
        {{ portable_dateadd(
            'day',
            'generated_number - 1',
            'min_date'
        ) }}::date as date_day

    from bounds
    cross join numbers

    where
        {{ portable_dateadd(
            'day',
            'generated_number - 1',
            'min_date'
        ) }}::date <= max_date

)

select
    cast(to_char(date_day, 'YYYYMMDD') as integer) as date_key,

    date_day,

    extract(year from date_day)::integer as year,
    extract(quarter from date_day)::integer as quarter,
    extract(month from date_day)::integer as month,
    extract(day from date_day)::integer as day_of_month,

    case
        when extract(dow from date_day)::integer = 0 then 7
        else extract(dow from date_day)::integer
    end as day_of_week,

    trim(to_char(date_day, 'Day')) as day_name,
    trim(to_char(date_day, 'Month')) as month_name,

    extract(week from date_day)::integer as week_of_year,

    case
        when extract(dow from date_day)::integer in (0, 6)
            then true
        else false
    end as is_weekend

from calendar