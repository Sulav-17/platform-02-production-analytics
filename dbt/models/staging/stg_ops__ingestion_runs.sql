with source_data as (

    select *
    from {{ source('warehouse', 'ingestion_runs') }}

)

select
    id as ingestion_run_id,
    source_name,
    started_at,
    completed_at,
    status,
    source_file,
    content_hash,
    rows_received,
    rows_loaded,
    error_message

from source_data
