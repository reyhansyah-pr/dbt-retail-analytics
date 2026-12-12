with source as (

    select * from {{ source('retail', 'raw_orders') }}

),

typed as (

    select
        order_id,
        customer_id,
        salesperson_id,
        lower(trim(status))                        as order_status,
        cast(order_placed_at as timestamp)         as order_placed_at,
        cast(updated_at as timestamp)              as updated_at

    from source

),

-- The source re-sends orders when their status changes. Keep the latest version.
deduplicated as (

    select *
    from typed
    qualify row_number() over (
        partition by order_id
        order by updated_at desc
    ) = 1

)

select
    *,
    cast(order_placed_at as date)                  as order_date
from deduplicated
