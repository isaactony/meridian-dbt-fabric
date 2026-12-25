-- One row per customer per batch. A duplicate that has an email beats one that does not.
with ranked as (
    select
        c.*,
        row_number() over (
            partition by c._batch_date, trim(c.customer_id)
            order by case when nullif(trim(c.email), '') is null then 1 else 0 end, c.signup_date
        ) as rn
    from {{ source('raw', 'customers') }} as c
    where nullif(trim(c.customer_id), '') is not null
)

select
    trim(customer_id)                                   as customer_id,
    concat_ws(' ', trim(first_name), trim(last_name))   as full_name,
    nullif(lower(trim(email)), '')                      as email,
    nullif(trim(phone), '')                             as phone,
    trim(city)                                          as city,
    case
        when lower(trim(region)) in ('north', 'n.')                       then 'North'
        when lower(trim(region)) in ('south', 'sth')                      then 'South'
        when lower(trim(region)) in ('east', 'e.')                        then 'East'
        when lower(trim(region)) = 'west'                                 then 'West'
        when lower(trim(region)) in ('central', 'centre', 'midlands')     then 'Central'
        else 'Unknown'
    end                                                 as region,
    trim(segment)                                       as segment,
    {{ parse_date('signup_date') }}                     as signup_date,
    cast(case when lower(trim(marketing_opt_in)) in ('y', 'yes') then 1 else 0 end as bit) as marketing_opt_in,
    _batch_date                                         as batch_date
from ranked
where rn = 1
