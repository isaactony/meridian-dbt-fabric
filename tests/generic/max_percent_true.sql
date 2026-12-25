{# Fails when, in any one batch, more than max_pct percent of the rows have the flag set. #}
{% test max_percent_true(model, column_name, max_pct, batch_column) %}
select
    {{ batch_column }},
    count(*) as row_count,
    sum(cast({{ column_name }} as int)) as flagged,
    cast(100.0 * sum(cast({{ column_name }} as int)) / count(*) as decimal(5,2)) as pct
from {{ model }}
group by {{ batch_column }}
having 100.0 * sum(cast({{ column_name }} as int)) / count(*) > {{ max_pct }}
{% endtest %}
