{{ config(materialized='incremental', unique_key='order_item_id', on_schema_change='append_new_columns') }}

select
    i.order_item_id,
    i.order_id,
    o.user_id,
    i.product_id,
    i.batch_id,
    o.order_date,
    i.quantity,
    i.unit_price,
    i.line_total,
    i.ingested_at
from {{ ref('stg_order_items') }} i
join {{ ref('stg_orders') }} o using (order_id)
{% if is_incremental() %}
where i.ingested_at > (select coalesce(max(ingested_at), '1900-01-01'::timestamp_ntz) from {{ this }})
{% endif %}
