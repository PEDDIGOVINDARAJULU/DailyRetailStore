{{ config(materialized='incremental', unique_key='order_id', on_schema_change='append_new_columns') }}

with items as (
    select
        order_id,
        count(*)            as item_count,
        sum(quantity)       as total_quantity,
        sum(line_total)     as items_total
    from {{ ref('stg_order_items') }}
    group by order_id
),

payments as (
    select
        order_id,
        sum(iff(payment_status = 'successful', amount, 0))  as amount_paid,
        any_value(payment_method)                           as payment_method,
        max(payment_at)                                     as last_payment_at
    from {{ ref('stg_payments') }}
    group by order_id
)

select
    o.order_id,
    o.user_id,
    o.batch_id,
    o.order_at,
    o.order_date,
    o.order_status,
    o.total_amount,
    coalesce(i.item_count, 0)           as item_count,
    coalesce(i.total_quantity, 0)       as total_quantity,
    coalesce(p.amount_paid, 0)          as amount_paid,
    p.payment_method,
    p.last_payment_at,
    o.total_amount = coalesce(i.items_total, 0)     as is_items_reconciled,
    o.total_amount = coalesce(p.amount_paid, 0)     as is_fully_paid,
    o.ingested_at
from {{ ref('stg_orders') }} o
left join items i using (order_id)
left join payments p using (order_id)
{% if is_incremental() %}
where o.ingested_at > (select coalesce(max(ingested_at), '1900-01-01'::timestamp_ntz) from {{ this }})
{% endif %}
