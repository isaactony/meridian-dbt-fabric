-- The latest version of every order. An order is an orphan when its customer had not been seen in any
-- file up to that batch. The test on is_orphan is the gate for everything that keeps history.
with ranked as (
    select o.*, row_number() over (partition by order_id order by batch_date desc) as version_rank
    from {{ ref('stg_orders') }} as o
),

known_customers as (
    select customer_id, min(batch_date) as first_seen
    from {{ ref('stg_customers') }}
    group by customer_id
)

select
    o.order_id, o.order_date, o.customer_id, o.store_id, o.channel, o.payment_method, o.order_status,
    o.shipping_fee, o.batch_date,
    cast(case when k.customer_id is null then 1 else 0 end as bit) as is_orphan
from ranked as o
left join known_customers as k
    on k.customer_id = o.customer_id and k.first_seen <= o.batch_date
where o.version_rank = 1
