select * from {{ source('planning', 'raw_sales_targets') }}
