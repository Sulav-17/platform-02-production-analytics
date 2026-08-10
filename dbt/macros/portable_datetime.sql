{% macro portable_dateadd(datepart, interval_expr, from_expr) %}
    {% if target.type == 'redshift' %}
        dateadd(
            {{ datepart }},
            cast({{ interval_expr }} as integer),
            {{ from_expr }}
        )
    {% elif target.type == 'postgres' %}
        (
            {{ from_expr }}
            + (
                interval '1 {{ datepart }}'
                * ({{ interval_expr }})
            )
        )
    {% else %}
        {{ exceptions.raise_compiler_error(
            "portable_dateadd does not support adapter: " ~ target.type
        ) }}
    {% endif %}
{% endmacro %}


{% macro portable_duration_seconds(start_expr, end_expr) %}
    {% if target.type == 'redshift' %}
        datediff(
            second,
            cast({{ start_expr }} as timestamp),
            cast({{ end_expr }} as timestamp)
        )
    {% elif target.type == 'postgres' %}
        cast(
            extract(
                epoch from (
                    {{ end_expr }} - {{ start_expr }}
                )
            )
            as bigint
        )
    {% else %}
        {{ exceptions.raise_compiler_error(
            "portable_duration_seconds does not support adapter: " ~ target.type
        ) }}
    {% endif %}
{% endmacro %}