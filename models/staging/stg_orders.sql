select
    order_id,
    payload:user_id::number                     as user_id,
    batch_id,
    payload:order_date::timestamp_ntz           as order_at,
    payload:order_date::date                    as order_date,
    lower(payload:order_status::string)         as order_status,
    payload:total_amount::number(12, 2)         as total_amount,
    payload:created_at::timestamp_ntz           as created_at,
    source_extracted_at,
    ingested_at
from {{ source('retailstore', 'raw_orders') }}
