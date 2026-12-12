-- Revenue must reconcile: the order-level fact and the line-level fact should
-- report exactly the same total net revenue. Returns a row only on mismatch.

with orders_total as (
    select sum(net_revenue) as net_revenue from {{ ref('fct_orders') }}
),

lines_total as (
    select sum(net_revenue) as net_revenue from {{ ref('fct_order_lines') }}
)

select
    orders_total.net_revenue as orders_net_revenue,
    lines_total.net_revenue  as lines_net_revenue
from orders_total
cross join lines_total
where abs(orders_total.net_revenue - lines_total.net_revenue) > 0.01
