select
    product_id,
    product_name,
    brand,
    category,
    sku,
    list_price,
    discount_percentage,
    rating,
    stock,
    availability_status,
    snapshot_date as as_of_date
from {{ ref('stg_products') }}
