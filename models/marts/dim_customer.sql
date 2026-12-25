-- History comes from the snapshot. Name, email, phone and opt-in come from the newest file, so a corrected
-- email shows on every version, old ones included.
select
    cast(h.dbt_scd_id as varchar(32))                               as customer_sk,
    cast(h.customer_id as varchar(50))                              as customer_id,
    cast(c.full_name as varchar(200))                               as full_name,
    cast(c.email as varchar(200))                                   as email,
    cast(c.phone as varchar(50))                                    as phone,
    cast(h.city as varchar(100))                                    as city,
    cast(h.region as varchar(50))                                   as region,
    cast(h.segment as varchar(50))                                  as segment,
    c.signup_date,
    c.marketing_opt_in,
    cast(h.dbt_valid_from as date)                                  as valid_from,
    cast(h.dbt_valid_to as date)                                    as valid_to,
    cast(case when h.dbt_valid_to = '9999-12-31' then 1 else 0 end as bit) as is_current
from {{ ref('snap_customers') }} as h
join {{ ref('int_customers_current') }} as c on c.customer_id = h.customer_id

union all

-- the member that orphan orders point at
select
    {{ unknown_customer_sk() }}, 'UNKNOWN', 'Unknown customer', null, null, 'Unknown', 'Unknown', 'Unknown', null,
    cast(0 as bit), cast('1900-01-01' as date), cast('9999-12-31' as date), cast(1 as bit)
