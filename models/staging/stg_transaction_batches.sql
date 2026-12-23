select
    batch_id,
    batch_date,
    status,
    source_status,
    order_count                                 as expected_order_count,
    order_item_count                            as expected_order_item_count,
    payment_count                               as expected_payment_count,
    source_updated_at,
    ingested_at
from {{ source('retailstore', 'raw_transaction_batches') }}
