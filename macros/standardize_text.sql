{#
    Trim a text column and convert it to Title Case, so values like
    '  MODERN TRADE ' and 'modern trade' both become 'Modern Trade'.

    Uses adapter.dispatch so the same model compiles on every warehouse:
    Snowflake and BigQuery have INITCAP; DuckDB does not.
#}
{% macro standardize_text(column_name) -%}
    {{ return(adapter.dispatch('standardize_text', 'retail_analytics')(column_name)) }}
{%- endmacro %}

{% macro default__standardize_text(column_name) -%}
    initcap(trim({{ column_name }}))
{%- endmacro %}

{% macro duckdb__standardize_text(column_name) -%}
    array_to_string(
        list_transform(
            string_split(lower(trim({{ column_name }})), ' '),
            lambda word: upper(word[1]) || word[2:]
        ),
        ' '
    )
{%- endmacro %}
