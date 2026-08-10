with ranked_runs as (

    select
        *,

        row_number() over (
            partition by source_name
            order by started_at desc
        ) as run_rank

    from {{ ref('int_ops__ingestion_run_health') }}

)

select
    source_name,

    ingestion_run_id as latest_ingestion_run_id,

    status as latest_status,

    started_at as latest_started_at,
    completed_at as latest_completed_at,

    run_duration_seconds as latest_run_duration_seconds,

    rows_received as latest_rows_received,
    rows_loaded as latest_rows_loaded,

    error_message as latest_error_message

from ranked_runs

where run_rank = 1
