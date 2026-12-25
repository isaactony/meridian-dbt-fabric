-- Some products arrive with a blank category, so it is filled from other products in the same subcategory.
with category_by_subcategory as (
    select trim(subcategory) as subcategory, max(trim(category)) as category
    from {{ source('raw', 'products') }}
    where nullif(trim(category), '') is not null
    group by trim(subcategory)
)

select
    trim(p.product_id)                                  as product_id,
    trim(p.product_name)                                as product_name,
    coalesce(nullif(trim(p.category), ''), k.category)  as category,
    trim(p.subcategory)                                 as subcategory,
    trim(p.brand)                                       as brand,
    {{ parse_money('p.unit_cost') }}                    as unit_cost,
    {{ parse_money('p.list_price') }}                   as list_price,
    {{ parse_date('p.launch_date') }}                   as launch_date,
    p._batch_date                                       as batch_date
from {{ source('raw', 'products') }} as p
left join category_by_subcategory as k on k.subcategory = trim(p.subcategory)
