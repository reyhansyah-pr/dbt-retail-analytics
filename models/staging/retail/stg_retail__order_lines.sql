with source as (

    select * from {{ source('retail', 'raw_order_lines') }}

),

renamed as (

    select
        order_line_id,
        order_id,
        sku_id,
        cast(quantity as integer)                                  as quantity,
        cast(unit_price as numeric(18, 2))                         as unit_price,
        -- Blank discount means no discount was applied.
        cast(coalesce(nullif(trim(discount_pct), ''), '0') as numeric(5, 4)) as discount_pct

    from source

)

select * from renamed
