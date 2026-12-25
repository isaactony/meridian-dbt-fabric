-- Duplicate lines and lines with no quantity are dropped.
with typed as (
    select
        trim(order_id)                                          as order_id,
        try_cast(line_number as int)                            as line_number,
        trim(product_id)                                        as product_id,
        try_cast(quantity as int)                               as quantity,
        {{ parse_money('unit_price') }}                         as unit_price,
        coalesce(try_cast(discount_pct as decimal(4,2)), 0)     as discount_pct,
        _folder                                                 as loaded_from,
        _batch_date                                             as batch_date
    from {{ source('raw', 'order_lines') }}
),

ranked as (
    select t.*, row_number() over (partition by order_id, line_number order by batch_date, product_id) as rn
    from typed as t
)

select order_id, line_number, product_id, quantity, unit_price, discount_pct, loaded_from, batch_date
from ranked
where rn = 1 and quantity > 0
