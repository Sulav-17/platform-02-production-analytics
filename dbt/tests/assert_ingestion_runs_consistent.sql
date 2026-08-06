select *

from {{ ref('stg_ops__ingestion_runs') }}

where
    rows_received < 0
    or rows_loaded < 0
    or completed_at < started_at
    or (
        status = 'completed'
        and completed_at is null
    )
    or (
        status = 'failed'
        and error_message is null
    )
