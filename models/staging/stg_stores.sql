select
    trim(store_id)                      as store_id,
    trim(store_name)                    as store_name,
    trim(channel)                       as channel,
    trim(city)                          as city,
    trim(region)                        as region,
    {{ parse_date('open_date') }}       as open_date,
    try_cast(floor_area_sqm as int)     as floor_area_sqm,
    _batch_date                         as batch_date
from {{ source('raw', 'stores') }}
