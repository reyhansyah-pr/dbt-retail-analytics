select * from {{ source('retail', 'raw_customers') }}
