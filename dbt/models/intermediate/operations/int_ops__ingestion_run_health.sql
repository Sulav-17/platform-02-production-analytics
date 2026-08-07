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

    completed_at - started_at as run_duration,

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
