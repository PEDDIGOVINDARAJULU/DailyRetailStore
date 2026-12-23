select *
from {{ ref('fct_order_items') }}
where line_total <> quantity * unit_price