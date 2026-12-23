select
    order_item_id,
    payload:order_id::number                    as order_id,
    payload:product_id::number                  as product_id,
    batch_id,
    payload:quantity::number                    as quantity,
    payload:unit_price::number(12, 2)           as unit_price,
    payload:line_total::number(12, 2)           as line_total,
    source_extracted_at,
    ingested_at
from {{ source('retailstore', 'raw_order_items') }}
