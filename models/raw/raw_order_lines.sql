select * from {{ source('retail', 'raw_order_lines') }}
