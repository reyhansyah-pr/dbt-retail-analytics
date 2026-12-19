select * from {{ source('retail', 'raw_products') }}
