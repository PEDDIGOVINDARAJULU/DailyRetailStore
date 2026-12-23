-- Compares counts declared by each batch with what actually landed in the raw tables.
with actuals as (
    select batch_id, count(*) as n, 'orders' as entity from {{ ref('stg_orders') }} group by batch_id
    union all
    select batch_id, count(*), 'order_items' from {{ ref('stg_order_items') }} group by batch_id
    union all
    select batch_id, count(*), 'payments' from {{ ref('stg_payments') }} group by batch_id
),

pivoted as (
    select
        batch_id,
        sum(iff(entity = 'orders', n, 0))       as actual_order_count,
        sum(iff(entity = 'order_items', n, 0))  as actual_order_item_count,
        sum(iff(entity = 'payments', n, 0))     as actual_payment_count
    from actuals
    group by batch_id
)

select
    b.batch_id,
    b.batch_date,
    b.status,
    b.expected_order_count,
    coalesce(p.actual_order_count, 0)       as actual_order_count,
    b.expected_order_item_count,
    coalesce(p.actual_order_item_count, 0)  as actual_order_item_count,
    b.expected_payment_count,
    coalesce(p.actual_payment_count, 0)     as actual_payment_count,
    b.expected_order_count = coalesce(p.actual_order_count, 0)
        and b.expected_order_item_count = coalesce(p.actual_order_item_count, 0)
        and b.expected_payment_count = coalesce(p.actual_payment_count, 0)  as is_reconciled
from {{ ref('stg_transaction_batches') }} b
left join pivoted p using (batch_id)
