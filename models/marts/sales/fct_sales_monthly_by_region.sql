{#
    Monthly revenue per region against the sales plan, with year-on-year growth.
    This is the table the executive Power BI dashboard reads from.
#}

with orders as (

    select * from {{ ref('fct_orders') }}
    where is_recognised_revenue

),

customers as (

    select customer_id, region from {{ ref('dim_customers') }}

),

targets as (

    select * from {{ ref('stg_planning__sales_targets') }}

),

monthly_actuals as (

    select
        cast({{ dbt.date_trunc('month', 'orders.order_date') }} as date) as sales_month,
        customers.region,
        count(distinct orders.order_id)            as order_count,
        count(distinct orders.customer_id)         as buying_customers,
        sum(orders.net_revenue)                    as net_revenue,
        sum(orders.gross_margin)                   as gross_margin

    from orders
    inner join customers
        on orders.customer_id = customers.customer_id
    group by 1, 2

),

with_targets as (

    select
        coalesce(monthly_actuals.sales_month, targets.target_month)  as sales_month,
        coalesce(monthly_actuals.region, targets.region)             as region,
        coalesce(monthly_actuals.order_count, 0)                     as order_count,
        coalesce(monthly_actuals.buying_customers, 0)                as buying_customers,
        coalesce(monthly_actuals.net_revenue, 0)                     as net_revenue,
        coalesce(monthly_actuals.gross_margin, 0)                    as gross_margin,
        targets.target_revenue

    from monthly_actuals
    full outer join targets
        on monthly_actuals.sales_month = targets.target_month
        and monthly_actuals.region = targets.region

)

select
    {{ surrogate_key(['sales_month', 'region']) }} as sales_month_region_key,
    sales_month,
    region,
    order_count,
    buying_customers,
    cast(net_revenue as numeric(18, 2))                                    as net_revenue,
    cast(gross_margin as numeric(18, 2))                                   as gross_margin,
    cast(target_revenue as numeric(18, 2))                                 as target_revenue,
    cast({{ safe_divide('net_revenue', 'target_revenue') }} as double)     as target_attainment_pct,
    cast(lag(net_revenue, 12) over (
        partition by region order by sales_month
    ) as numeric(18, 2))                                                   as net_revenue_prior_year,
    cast({{ safe_divide(
        'net_revenue - lag(net_revenue, 12) over (partition by region order by sales_month)',
        'lag(net_revenue, 12) over (partition by region order by sales_month)'
    ) }} as double)                                                        as yoy_growth_pct

from with_targets
