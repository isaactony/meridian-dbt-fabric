-- The joins to the dimensions must not lose or repeat a sale.
select f.net_sales as fact_total, r.net_sales as report_total
from (select sum(net_sales) as net_sales from {{ ref('fact_sales') }}) as f
cross join (select sum(net_sales) as net_sales from {{ ref('sales') }}) as r
where f.net_sales <> r.net_sales
