{# Two versions of the same thing must never be true on the same day. #}
{% test no_overlapping_versions(model, id_column) %}
select a.{{ id_column }}, a.valid_from, a.valid_to, b.valid_from as other_from
from {{ model }} as a
join {{ model }} as b
    on b.{{ id_column }} = a.{{ id_column }}
    and b.valid_from > a.valid_from
    and b.valid_from < a.valid_to
{% endtest %}

{% test one_current_version(model, id_column) %}
select {{ id_column }}, sum(cast(is_current as int)) as current_versions
from {{ model }}
group by {{ id_column }}
having sum(cast(is_current as int)) <> 1
{% endtest %}
