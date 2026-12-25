-- Targets are sent again in full, so the newest file wins for each store and month.
with ranked as (
    select t.*, row_number() over (partition by store_id, month_start order by batch_date desc) as rn
    from {{ ref('stg_sales_targets') }} as t
    where month_start is not null and target_amount is not null
)

select s.store_sk, {{ date_key('t.month_start') }} as date_key, t.month_start, t.target_amount
from ranked as t
join {{ ref('dim_store') }} as s on s.store_id = t.store_id
where t.rn = 1
