select
    trim(store_id)                                      as store_id,
    try_convert(date, trim([month]) + '-01', 23)        as month_start,
    try_cast(target_amount as decimal(12,2))            as target_amount,
    _batch_date                                         as batch_date
from {{ source('raw', 'sales_targets') }}
