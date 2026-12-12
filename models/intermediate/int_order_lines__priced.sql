{#
    One row per order line, with order context and the full revenue waterfall:
    gross revenue -> discount -> net revenue -> cost of goods -> gross margin.
#}

with order_lines as (

    select * from {{ ref('stg_retail__order_lines') }}

),

orders as (

    select * from {{ ref('stg_retail__orders') }}

),

products as (

    select * from {{ ref('stg_retail__products') }}

),

joined as (

    select
        order_lines.order_line_id,
        order_lines.order_id,
        orders.customer_id,
        orders.salesperson_id,
        order_lines.sku_id,
        orders.order_status,
        orders.order_date,
        orders.order_placed_at,
        orders.updated_at                                    as order_updated_at,

        order_lines.quantity,
        order_lines.unit_price,
        order_lines.discount_pct,
        products.unit_cost,

        order_lines.quantity * order_lines.unit_price        as gross_revenue,
        order_lines.quantity * order_lines.unit_price
            * order_lines.discount_pct                       as discount_amount,
        order_lines.quantity * products.unit_cost            as cost_of_goods

    from order_lines
    inner join orders
        on order_lines.order_id = orders.order_id
    inner join products
        on order_lines.sku_id = products.sku_id

)

select
    *,
    gross_revenue - discount_amount                          as net_revenue,
    gross_revenue - discount_amount - cost_of_goods          as gross_margin,
    -- Only completed orders count as recognised revenue.
    order_status = 'completed'                               as is_recognised_revenue
from joined
