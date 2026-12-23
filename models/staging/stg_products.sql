-- Latest snapshot per product.
select
    product_id,
    payload:title::string                       as product_name,
    payload:brand::string                       as brand,
    payload:category::string                    as category,
    payload:sku::string                         as sku,
    payload:price::number(12, 2)                as list_price,
    payload:discountPercentage::number(5, 2)    as discount_percentage,
    payload:rating::number(4, 2)                as rating,
    payload:stock::number                       as stock,
    payload:availabilityStatus::string          as availability_status,
    snapshot_date,
    ingested_at
from {{ source('retailstore', 'raw_products') }}
qualify row_number() over (partition by product_id order by snapshot_date desc, ingested_at desc) = 1
