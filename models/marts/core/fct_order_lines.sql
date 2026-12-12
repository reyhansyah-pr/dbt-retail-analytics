{{
    config(
        materialized = 'incremental',
        unique_key = 'order_line_id',
        incremental_strategy = 'delete+insert',
        on_schema_change = 'append_new_columns'
    )
}}

{#
    Incremental: on each run, only orders updated since the last load (minus a
    small lookback window for late-arriving status changes) are reprocessed.
    Run with --full-refresh to rebuild from scratch.
#}

select *
from {{ ref('int_order_lines__priced') }}

{% if is_incremental() %}
where order_updated_at >= (
    select max(order_updated_at) - interval '{{ var("incremental_lookback_days") }} days'
    from {{ this }}
)
{% endif %}
