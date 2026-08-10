with runs as (

    select *
    from {{ ref('stg_ops__ingestion_runs') }}

)

select
    ingestion_run_id,
    source_name,
    started_at,
    completed_at,
    status,

    {{ portable_duration_seconds(
        'started_at',
        'completed_at'
    ) }} as run_duration_seconds,

    rows_received,
    rows_loaded,

    case
        when rows_received = 0 then null
        else
            round(
                rows_loaded::numeric
                / rows_received::numeric,
                4
            )
    end as load_change_ratio,

    error_message,
    source_file,
    content_hash

from runs
