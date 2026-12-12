select
    sku_id,
    product_name,
    brand,
    category,
    pack_size,
    unit_cost,
    list_price,
    {{ safe_divide('list_price - unit_cost', 'list_price') }}   as list_margin_pct,
    launched_on

from {{ ref('stg_retail__products') }}
