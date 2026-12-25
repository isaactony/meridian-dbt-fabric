{#
  dbt transforms data that is already in the warehouse, so something else has to put it there.
  Here that is COPY INTO, wrapped in a macro so the whole load is still one tool:

      dbt run-operation load_batch --args '{folder: raw}'
      dbt run-operation load_batch --args '{folder: incoming/2026-01-01}'

  Every batch is kept in raw with the folder and date it came from. A folder that was already loaded is
  skipped, and a new one is refused until the previous one has been built, because the snapshots compare
  one batch at a time.
#}
{% macro raw_tables() %}
    {% do return({
        'customers':     {'file': 'customers*.csv',     'columns': ['customer_id', 'first_name', 'last_name', 'email', 'phone', 'city', 'region', 'segment', 'signup_date', 'marketing_opt_in']},
        'products':      {'file': 'products*.csv',      'columns': ['product_id', 'product_name', 'category', 'subcategory', 'brand', 'unit_cost', 'list_price', 'launch_date']},
        'stores':        {'file': 'stores*.csv',        'columns': ['store_id', 'store_name', 'channel', 'city', 'region', 'open_date', 'floor_area_sqm']},
        'orders':        {'file': 'orders*.csv',        'columns': ['order_id', 'order_date', 'customer_id', 'store_id', 'channel', 'payment_method', 'order_status', 'shipping_fee']},
        'order_lines':   {'file': 'order_lines*.csv',   'columns': ['order_id', 'line_number', 'product_id', 'quantity', 'unit_price', 'discount_pct']},
        'returns':       {'file': 'returns*.csv',       'columns': ['return_id', 'order_id', 'product_id', 'return_date', 'return_reason', 'quantity_returned', 'refund_amount']},
        'sales_targets': {'file': 'sales_targets*.csv', 'columns': ['store_id', 'month', 'target_amount']}
    }) %}
{% endmacro %}

{% macro prepare_raw() %}
    {% do run_query("if schema_id('raw') is null exec('create schema raw')") %}
    {% do run_query("if object_id('raw.batches') is null create table raw.batches (folder varchar(100) not null, batch_date date not null, loaded_at datetime2(6) not null)") %}
    {% for name, t in raw_tables().items() %}
        {% set cols %}{% for c in t['columns'] %}[{{ c }}] varchar(200){% if not loop.last %}, {% endif %}{% endfor %}{% endset %}
        {% do run_query("if object_id('raw.landing_" ~ name ~ "') is null create table raw.landing_" ~ name ~ " (" ~ cols ~ ")") %}
        {% do run_query("if object_id('raw." ~ name ~ "') is null create table raw." ~ name ~ " (" ~ cols ~ ", _folder varchar(100) not null, _batch_date date not null)") %}
        {% do run_query("truncate table raw.landing_" ~ name) %}
    {% endfor %}
{% endmacro %}

{% macro load_batch(folder, copy=true) %}
    {% set batch_date = '1900-01-01' if folder == 'raw' else folder.split('/')[-1] %}

    {% if copy %}{% do prepare_raw() %}{% endif %}

    {% if run_query("select count(*) from raw.batches where folder = '" ~ folder ~ "'").rows[0][0] > 0 %}
        {% do log(folder ~ ' was already loaded, nothing to do', info=true) %}
        {% do return('') %}
    {% endif %}
    {% do check_previous_batch_is_built() %}

    {% if copy %}
        {% if not var('landing_root') %}
            {% do exceptions.raise_compiler_error('Set MERIDIAN_LANDING_ROOT to the OneLake folder that holds the files') %}
        {% endif %}
        {% for name, t in raw_tables().items() %}
            {% do run_query("copy into raw.landing_" ~ name ~ " from '" ~ var('landing_root') ~ "/" ~ folder ~ "/" ~ t['file']
                            ~ "' with (file_type = 'CSV', firstrow = 2, encoding = 'UTF8')") %}
        {% endfor %}
    {% endif %}

    {% for name, t in raw_tables().items() %}
        {% set cols = '[' ~ t['columns'] | join('], [') ~ ']' %}
        {% set n = run_query("select count(*) from raw.landing_" ~ name).rows[0][0] %}
        {% do run_query("insert into raw." ~ name ~ " (" ~ cols ~ ", _folder, _batch_date) select " ~ cols ~ ", '" ~ folder ~ "', '" ~ batch_date ~ "' from raw.landing_" ~ name) %}
        {% do log('  ' ~ name ~ ': ' ~ (n ~ ' rows' if n else 'no file'), info=true) %}
    {% endfor %}
    {% do run_query("insert into raw.batches (folder, batch_date, loaded_at) values ('" ~ folder ~ "', '" ~ batch_date ~ "', sysutcdatetime())") %}
    {% do log('Loaded ' ~ folder ~ ' as batch ' ~ batch_date, info=true) %}
{% endmacro %}

{% macro check_previous_batch_is_built() %}
    {% set last_batch = run_query("select convert(varchar(10), max(batch_date), 23) from raw.batches").rows[0][0] %}
    {% if last_batch %}
        {% set fact = adapter.get_relation(target.database, generate_schema_name('dw', none), 'fact_sales') %}
        {% set built = run_query("select convert(varchar(10), max(updated_batch), 23) from " ~ fact).rows[0][0] if fact else none %}
        {% if built != last_batch %}
            {% do exceptions.raise_compiler_error('Batch ' ~ last_batch ~ ' is loaded but not built yet. Run dbt build first, or remove_batch if it is bad.') %}
        {% endif %}
    {% endif %}
{% endmacro %}

{# Takes a bad batch back out of raw, so the file can be fixed and sent again. #}
{% macro remove_batch(folder) %}
    {% for name in raw_tables() %}
        {% do run_query("delete from raw." ~ name ~ " where _folder = '" ~ folder ~ "'") %}
    {% endfor %}
    {% do run_query("delete from raw.batches where folder = '" ~ folder ~ "'") %}
    {% do log('Removed ' ~ folder, info=true) %}
{% endmacro %}
