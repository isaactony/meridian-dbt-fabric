-- One row per order per batch. The same order can come back in a later batch with a new status.
with ranked as (
    select o.*, row_number() over (partition by o._batch_date, trim(o.order_id) order by o.order_date) as rn
    from {{ source('raw', 'orders') }} as o
)

select
    trim(order_id)                                                          as order_id,
    {{ parse_date('order_date') }}                                          as order_date,
    trim(customer_id)                                                       as customer_id,
    trim(store_id)                                                          as store_id,
    upper(left(trim(channel), 1)) + lower(substring(trim(channel), 2, 50))  as channel,
    trim(payment_method)                                                    as payment_method,
    trim(order_status)                                                      as order_status,
    {{ parse_money('shipping_fee') }}                                       as shipping_fee,
    _batch_date                                                             as batch_date
from ranked
where rn = 1
