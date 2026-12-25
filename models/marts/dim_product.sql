-- History comes from the snapshot. Name, brand and launch date come from the newest file.
select
    cast(h.dbt_scd_id as varchar(32))                               as product_sk,
    cast(h.product_id as varchar(50))                               as product_id,
    cast(p.product_name as varchar(200))                            as product_name,
    cast(h.category as varchar(100))                                as category,
    cast(h.subcategory as varchar(100))                             as subcategory,
    cast(p.brand as varchar(100))                                   as brand,
    h.unit_cost,
    h.list_price,
    cast(case
        when h.list_price < 25 then 'Under 25'
        when h.list_price < 100 then '25-99'
        when h.list_price < 500 then '100-499'
        else '500+'
    end as varchar(10))                                             as price_band,
    p.launch_date,
    cast(h.dbt_valid_from as date)                                  as valid_from,
    cast(h.dbt_valid_to as date)                                    as valid_to,
    cast(case when h.dbt_valid_to = '9999-12-31' then 1 else 0 end as bit) as is_current
from {{ ref('snap_products') }} as h
join {{ ref('int_products_current') }} as p on p.product_id = h.product_id
