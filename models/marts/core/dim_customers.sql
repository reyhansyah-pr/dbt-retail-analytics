with customers as (

    select * from {{ ref('stg_retail__customers') }}

),

orders as (

    select * from {{ ref('fct_orders') }}
    where is_recognised_revenue

),

-- "Today" is the last day with data, so the model gives the same answer
-- no matter when it runs.
as_of as (

    select max(order_date) as as_of_date from {{ ref('fct_orders') }}

),

customer_orders as (

    select
        customer_id,
        min(order_date)          as first_order_date,
        max(order_date)          as last_order_date,
        count(*)                 as lifetime_orders,
        sum(net_revenue)         as lifetime_net_revenue,
        sum(gross_margin)        as lifetime_gross_margin

    from orders
    group by customer_id

),

-- ABC classification: A customers make up the first 80% of revenue,
-- B the next 15%, C the remaining 5%.
abc as (

    select
        customer_id,
        sum(lifetime_net_revenue) over (
            order by lifetime_net_revenue desc, customer_id
            rows between unbounded preceding and current row
        ) / sum(lifetime_net_revenue) over ()        as cumulative_revenue_share

    from customer_orders

)

select
    customers.customer_id,
    customers.outlet_name,
    customers.channel,
    customers.region,
    customers.city,
    customers.created_at,

    customer_orders.first_order_date,
    customer_orders.last_order_date,
    coalesce(customer_orders.lifetime_orders, 0)            as lifetime_orders,
    coalesce(customer_orders.lifetime_net_revenue, 0)       as lifetime_net_revenue,
    coalesce(customer_orders.lifetime_gross_margin, 0)      as lifetime_gross_margin,
    {{ safe_divide('customer_orders.lifetime_net_revenue', 'customer_orders.lifetime_orders') }}
                                                            as average_order_value,

    case
        when abc.cumulative_revenue_share is null then null
        when abc.cumulative_revenue_share <= 0.80 then 'A'
        when abc.cumulative_revenue_share <= 0.95 then 'B'
        else 'C'
    end                                                     as abc_segment,

    case
        when customer_orders.last_order_date is null then 'Never ordered'
        when customer_orders.last_order_date >= as_of.as_of_date - interval '30 days' then 'Active'
        when customer_orders.last_order_date >= as_of.as_of_date - interval '90 days' then 'At risk'
        else 'Churned'
    end                                                     as activity_status

from customers
cross join as_of
left join customer_orders
    on customers.customer_id = customer_orders.customer_id
left join abc
    on customers.customer_id = abc.customer_id
