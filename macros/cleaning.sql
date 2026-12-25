{# The source systems write dates as 2023-01-31, 31/01/2023, 2023/01/31 and 31-Jan-2023. #}
{% macro parse_date(column) -%}
    case
        when trim({{ column }}) like '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' then try_convert(date, trim({{ column }}), 23)
        when trim({{ column }}) like '[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9]' then try_convert(date, trim({{ column }}), 103)
        when trim({{ column }}) like '[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9]' then try_convert(date, trim({{ column }}), 111)
        when trim({{ column }}) like '[0-9][0-9]-[A-Za-z][A-Za-z][A-Za-z]-[0-9][0-9][0-9][0-9]'
            then try_convert(date, replace(trim({{ column }}), '-', ' '), 106)
    end
{%- endmacro %}

{# Turns '£1,234.50', '$99' or ' 12.00 ' into a decimal. #}
{% macro parse_money(column) -%}
    try_cast(replace(replace(replace(replace(trim({{ column }}), N'£', ''), '$', ''), ',', ''), ' ', '') as decimal(10,2))
{%- endmacro %}

{# 2024-03-05 becomes 20240305. #}
{% macro date_key(column) -%}
    year({{ column }}) * 10000 + month({{ column }}) * 100 + day({{ column }})
{%- endmacro %}

{# The key of the row that orders with no known customer point at. #}
{% macro unknown_customer_sk() -%}
    cast('UNKNOWN' as varchar(32))
{%- endmacro %}
