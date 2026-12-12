with source as (

    select * from {{ source('retail', 'raw_customers') }}

),

renamed as (

    select
        customer_id,
        trim(outlet_name)                          as outlet_name,
        {{ standardize_text('channel') }}          as channel,
        {{ standardize_text('region') }}           as region,
        trim(city)                                 as city,
        cast(created_at as timestamp)              as created_at

    from source

)

select * from renamed
