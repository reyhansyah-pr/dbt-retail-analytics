-- A customer can't order before their account exists.

select
    orders.order_id,
    orders.order_date,
    customers.created_at
from {{ ref('fct_orders') }} as orders
inner join {{ ref('dim_customers') }} as customers
    on orders.customer_id = customers.customer_id
where orders.order_date < cast(customers.created_at as date)
