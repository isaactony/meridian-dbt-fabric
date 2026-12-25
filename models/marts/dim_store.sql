with ranked as (
    select s.*, row_number() over (partition by store_id order by batch_date desc) as rn
    from {{ ref('stg_stores') }} as s
)

select
    cast({{ dbt.hash('store_id') }} as varchar(32)) as store_sk,
    store_id, store_name, channel, city, region, open_date, floor_area_sqm
from ranked
where rn = 1
