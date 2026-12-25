select
    d.[year],
    count(distinct f.order_id)  as orders,
    sum(f.net_sales)            as net_sales,
    sum(f.gross_profit)         as gross_profit,
    cast(100.0 * sum(f.gross_profit) / nullif(sum(f.net_sales), 0) as decimal(5,2)) as margin_pct
from {{ ref('fact_sales') }} as f
join {{ ref('dim_date') }} as d on d.date_key = f.date_key
group by d.[year]
