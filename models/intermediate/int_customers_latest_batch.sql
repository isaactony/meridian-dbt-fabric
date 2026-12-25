-- What the snapshot compares: only the customers in the newest batch.
-- The line below makes the snapshot wait for the orphan test on int_orders.
-- depends_on: {{ ref('int_orders') }}
select customer_id, city, region, segment, batch_date
from {{ ref('stg_customers') }}
where batch_date = (select max(batch_date) from {{ source('raw', 'batches') }})
