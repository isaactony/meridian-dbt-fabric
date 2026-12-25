-- The customer and store come from the sale, so a return points at the same customer version as its order.
with sales as (
    select order_id, min(customer_sk) as customer_sk, min(store_sk) as store_sk, min(order_date) as order_date
    from {{ ref('fact_sales') }}
    group by order_id
)

select
    cast(r.return_id as varchar(20))        as return_id,
    cast(r.order_id as varchar(20))         as order_id,
    {{ date_key('r.return_date') }}         as date_key,
    r.return_date,
    o.customer_sk,
    p.product_sk,
    o.store_sk,
    cast(r.return_reason as varchar(100))   as return_reason,
    r.quantity_returned,
    r.refund_amount
from {{ ref('stg_returns') }} as r
left join sales as o on o.order_id = r.order_id
left join {{ ref('dim_product') }} as p
    on p.product_id = r.product_id
    and coalesce(o.order_date, r.return_date) >= p.valid_from
    and coalesce(o.order_date, r.return_date) < p.valid_to
