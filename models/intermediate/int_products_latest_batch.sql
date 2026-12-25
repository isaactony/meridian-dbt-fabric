-- What the snapshot compares: only the products in the newest batch.
-- The line below makes the snapshot wait for the orphan test on int_orders.
-- depends_on: {{ ref('int_orders') }}
select product_id, category, subcategory, unit_cost, list_price, batch_date
from {{ ref('stg_products') }}
where batch_date = (select max(batch_date) from {{ source('raw', 'batches') }})
