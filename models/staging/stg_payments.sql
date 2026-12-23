select
    payment_id,
    payload:order_id::number                    as order_id,
    batch_id,
    payload:payment_date::timestamp_ntz         as payment_at,
    lower(payload:payment_method::string)       as payment_method,
    lower(payload:payment_status::string)       as payment_status,
    payload:amount::number(12, 2)               as amount,
    source_extracted_at,
    ingested_at
from {{ source('retailstore', 'raw_payments') }}
