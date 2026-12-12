with source as (

    select * from {{ source('retail', 'raw_products') }}

),

renamed as (

    select
        sku_id,
        trim(product_name)                          as product_name,
        trim(brand)                                as brand,
        {{ standardize_text('category') }}         as category,
        trim(pack_size)                            as pack_size,
        cast(unit_cost as numeric(18, 2))          as unit_cost,
        cast(list_price as numeric(18, 2))         as list_price,
        cast(launched_at as date)                  as launched_on

    from source

)

select * from renamed
