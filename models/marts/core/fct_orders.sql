with order_lines as (

    select * from {{ ref('fct_order_lines') }}

),

orders as (

    select * from {{ ref('stg_retail__orders') }}

),

order_totals as (

    select
        order_id,
        count(*)                        as line_count,
        sum(quantity)                   as total_quantity,
        sum(gross_revenue)              as gross_revenue,
        sum(discount_amount)            as discount_amount,
        sum(net_revenue)                as net_revenue,
        sum(cost_of_goods)              as cost_of_goods,
        sum(gross_margin)               as gross_margin

    from order_lines
    group by order_id

)

select
    orders.order_id,
    orders.customer_id,
    orders.salesperson_id,
    orders.order_status,
    orders.order_date,
    orders.order_placed_at,
    orders.updated_at,
    orders.order_status = 'completed'                           as is_recognised_revenue,

    order_totals.line_count,
    order_totals.total_quantity,
    order_totals.gross_revenue,
    order_totals.discount_amount,
    order_totals.net_revenue,
    order_totals.cost_of_goods,
    order_totals.gross_margin,
    {{ safe_divide('order_totals.gross_margin', 'order_totals.net_revenue') }} as gross_margin_pct

from orders
inner join order_totals
    on orders.order_id = order_totals.order_id
