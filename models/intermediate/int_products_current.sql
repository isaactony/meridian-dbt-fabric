-- The newest row for every product, whichever batch it came in.
with ranked as (
    select s.*, row_number() over (partition by product_id order by batch_date desc) as rn
    from {{ ref('stg_products') }} as s
)

select * from ranked where rn = 1
