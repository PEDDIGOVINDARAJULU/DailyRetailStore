with order_stats as (
    select
        user_id,
        count(*)            as lifetime_orders,
        sum(total_amount)   as lifetime_revenue,
        min(order_date)     as first_order_date,
        max(order_date)     as last_order_date
    from {{ ref('stg_orders') }}
    group by user_id
)

select
    u.user_id,
    u.first_name,
    u.last_name,
    u.email,
    u.gender,
    u.age,
    u.city,
    u.state,
    u.country,
    coalesce(s.lifetime_orders, 0)      as lifetime_orders,
    coalesce(s.lifetime_revenue, 0)     as lifetime_revenue,
    s.first_order_date,
    s.last_order_date
from {{ ref('stg_users') }} u
left join order_stats s using (user_id)
