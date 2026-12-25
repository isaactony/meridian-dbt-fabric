select
    customer_id, customer_sk, full_name, city, region, segment, valid_from,
    case when valid_to = '9999-12-31' then null else valid_to end as valid_to,
    is_current
from {{ ref('dim_customer') }}
