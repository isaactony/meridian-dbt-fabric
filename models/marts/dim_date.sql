with digits as (
    select n from (values (0), (1), (2), (3), (4), (5), (6), (7), (8), (9)) as v(n)
),

days as (
    select dateadd(day, a.n + 10 * b.n + 100 * c.n + 1000 * d.n, cast('2023-01-01' as date)) as d
    from digits as a cross join digits as b cross join digits as c cross join digits as d
    where a.n + 10 * b.n + 100 * c.n + 1000 * d.n <= datediff(day, '2023-01-01', '2026-12-31')
)

select
    {{ date_key('d') }}                                         as date_key,
    d                                                           as [date],
    year(d)                                                     as [year],
    cast('Q' + cast(datepart(quarter, d) as varchar(1)) as varchar(2)) as [quarter],
    month(d)                                                    as month_num,
    cast(left(datename(month, d), 3) as varchar(3))             as month_name,
    cast(convert(varchar(7), d, 23) as varchar(7))              as year_month,
    datepart(iso_week, d)                                       as week_of_year,
    cast(left(datename(weekday, d), 3) as varchar(3))           as day_name,
    cast(case when datename(weekday, d) in ('Saturday', 'Sunday') then 1 else 0 end as bit) as is_weekend
from days
