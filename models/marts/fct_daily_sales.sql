select
    order_date,
    count(*)                        as orders,
    count(distinct user_id)         as customers,
    sum(total_quantity)             as units_sold,
    sum(total_amount)               as gross_revenue,
    sum(amount_paid)                as amount_paid,
    avg(total_amount)               as avg_order_value
from {{ ref('fct_orders') }}
group by order_date
