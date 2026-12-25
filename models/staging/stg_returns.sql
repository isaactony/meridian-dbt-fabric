select
    trim(return_id)                         as return_id,
    trim(order_id)                          as order_id,
    trim(product_id)                        as product_id,
    {{ parse_date('return_date') }}         as return_date,
    trim(return_reason)                     as return_reason,
    try_cast(quantity_returned as int)      as quantity_returned,
    {{ parse_money('refund_amount') }}      as refund_amount,
    _batch_date                             as batch_date
from {{ source('raw', 'returns') }}
