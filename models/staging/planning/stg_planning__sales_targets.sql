with source as (

    select * from {{ source('planning', 'raw_sales_targets') }}

)

select
    cast(target_month || '-01' as date)            as target_month,
    {{ standardize_text('region') }}               as region,
    cast(target_revenue_idr as numeric(18, 2))     as target_revenue

from source
