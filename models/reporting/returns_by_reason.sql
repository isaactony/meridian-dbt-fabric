select p.category, r.return_reason, count(*) as returns, sum(r.refund_amount) as refunded
from {{ ref('fact_returns') }} as r
left join {{ ref('dim_product') }} as p on p.product_sk = r.product_sk
group by p.category, r.return_reason
