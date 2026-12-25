-- One row per order line, without cancelled orders. The customer and product keys are the versions that
-- were true on the order date.
--
-- After the first run only orders from batches newer than the table are processed. An older order that comes
-- back with a new status replaces its own lines, and one that comes back cancelled is removed by the post-hook.
{{ config(
    materialized='incremental',
    incremental_strategy='merge',
    unique_key=['order_id', 'line_number'],
    on_schema_change='fail',
    post_hook="delete from {{ this }} where order_id in (select order_id from {{ ref('int_orders') }} where order_status = 'Cancelled')"
) }}

select
    cast(l.order_id as varchar(20))                                     as order_id,
    l.line_number,
    {{ date_key('o.order_date') }}                                      as date_key,
    o.order_date,
    case when o.is_orphan = 1 then {{ unknown_customer_sk() }} else c.customer_sk end as customer_sk,
    p.product_sk,
    s.store_sk,
    cast(o.channel as varchar(20))                                      as channel,
    cast(o.payment_method as varchar(50))                               as payment_method,
    cast(o.order_status as varchar(20))                                 as order_status,
    l.quantity,
    l.unit_price,
    cast(l.discount_pct as decimal(4,2))                                as discount_pct,
    m.gross_sales,
    m.discount_amount,
    cast(m.gross_sales - m.discount_amount as decimal(14,2))            as net_sales,
    cast(l.quantity * p.unit_cost as decimal(14,2))                     as cost_amount,
    cast(m.gross_sales - m.discount_amount - l.quantity * p.unit_cost as decimal(14,2)) as gross_profit,
    cast(case when o.order_status = 'Returned' then 1 else 0 end as bit) as is_returned,
    cast(l.loaded_from as varchar(100))                                 as loaded_from,
    o.batch_date                                                        as updated_batch
from {{ ref('stg_order_lines') }} as l
join {{ ref('int_orders') }} as o on o.order_id = l.order_id
cross apply (
    select
        cast(l.quantity * l.unit_price as decimal(14,2))                            as gross_sales,
        cast(round(l.quantity * l.unit_price * l.discount_pct, 2) as decimal(14,2)) as discount_amount
) as m
left join {{ ref('dim_customer') }} as c
    on c.customer_id = o.customer_id and o.order_date >= c.valid_from and o.order_date < c.valid_to
left join {{ ref('dim_product') }} as p
    on p.product_id = l.product_id and o.order_date >= p.valid_from and o.order_date < p.valid_to
left join {{ ref('dim_store') }} as s on s.store_id = o.store_id
where o.order_status <> 'Cancelled'
  and o.order_date is not null
{% if is_incremental() %}
  and o.batch_date > (select max(updated_batch) from {{ this }})
{% endif %}
