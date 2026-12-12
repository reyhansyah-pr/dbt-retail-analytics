with spine as (

    {{ dbt.date_spine(
        datepart = "day",
        start_date = "cast('2024-01-01' as date)",
        end_date = "cast('2026-01-01' as date)"
    ) }}

)

select
    cast(date_day as date)                                  as date_day,
    extract(year from date_day)                             as year_number,
    extract(quarter from date_day)                          as quarter_number,
    extract(month from date_day)                            as month_number,
    cast({{ dbt.date_trunc('month', 'date_day') }} as date) as month_start,
    extract(isodow from date_day)                           as iso_day_of_week,
    extract(isodow from date_day) in (6, 7)                 as is_weekend

from spine
