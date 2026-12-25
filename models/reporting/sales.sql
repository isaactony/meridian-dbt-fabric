-- One wide row per order line, with the customer and product as they were on the order date.
select
    f.order_id, f.line_number, f.order_date, d.[year], d.[quarter], d.year_month, d.month_name, d.day_name, d.is_weekend,
    c.customer_id, c.full_name as customer_name, c.city as customer_city, c.region as customer_region, c.segment as customer_segment,
    p.product_id, p.product_name, p.category, p.subcategory, p.brand, p.price_band,
    s.store_id, s.store_name, s.region as store_region,
    f.channel, f.payment_method, f.order_status, f.is_returned,
    f.quantity, f.unit_price, f.discount_pct, f.gross_sales, f.discount_amount, f.net_sales, f.cost_amount, f.gross_profit
from {{ ref('fact_sales') }} as f
join {{ ref('dim_date') }} as d on d.date_key = f.date_key
left join {{ ref('dim_customer') }} as c on c.customer_sk = f.customer_sk
left join {{ ref('dim_product') }} as p on p.product_sk = f.product_sk
left join {{ ref('dim_store') }} as s on s.store_sk = f.store_sk
