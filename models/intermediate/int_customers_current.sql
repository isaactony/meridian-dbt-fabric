-- The newest row for every customer, whichever batch it came in.
with ranked as (
    select s.*, row_number() over (partition by customer_id order by batch_date desc) as rn
    from {{ ref('stg_customers') }} as s
)

select * from ranked where rn = 1
