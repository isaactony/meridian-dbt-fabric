with actual as (
    select store_sk, datefromparts(year(order_date), month(order_date), 1) as month_start, sum(net_sales) as net_sales
    from {{ ref('fact_sales') }}
    group by store_sk, datefromparts(year(order_date), month(order_date), 1)
)

select
    s.store_id, s.store_name, s.region, t.month_start, t.target_amount,
    coalesce(a.net_sales, 0) as net_sales,
    cast(100.0 * coalesce(a.net_sales, 0) / nullif(t.target_amount, 0) as decimal(7,2)) as pct_of_target
from {{ ref('fact_sales_target') }} as t
join {{ ref('dim_store') }} as s on s.store_sk = t.store_sk
left join actual as a on a.store_sk = t.store_sk and a.month_start = t.month_start
