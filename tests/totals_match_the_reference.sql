-- Any year that differs from the independent totals by even a penny comes back as a row and fails the build.
select e.[year], e.orders as expected_orders, a.orders, e.net_sales as expected_net_sales, a.net_sales,
       e.gross_profit as expected_gross_profit, a.gross_profit
from {{ ref('expected_sales_by_year') }} as e
left join {{ ref('sales_by_year') }} as a on a.[year] = e.[year]
where a.[year] is null
   or a.orders <> e.orders
   or a.net_sales <> e.net_sales
   or a.gross_profit <> e.gross_profit
