{#
  The real schemas (stg, dw, rpt) are only used when the target's own schema is dbo. Any other schema becomes
  a prefix (dev_stg, dev_dw), so a developer never writes over the real star. The check is on the schema and
  not on the target's name because a Fabric dbt job always calls its target dev.
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- elif target.schema == 'dbo' -%}
        {{ custom_schema_name | trim }}
    {%- else -%}
        {{ target.schema }}_{{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
