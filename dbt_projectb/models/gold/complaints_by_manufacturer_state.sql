-- materialized='table', gold is rebuilt from silver on every run
{{config(materialized='table')}}

-- complaints per manufacturer state: GROUP BY 1 squashes the complaints into one row per state,
-- and COUNT(incident_report_number) counts how many complaints were filed against manufacturers from that state.
-- complaints without a linked company have no state, so they all land in one NULL row.

SELECT manufacturer_state, COUNT(incident_report_number) as incident_count
FROM {{ref ('incident_details_enriched') }}
GROUP BY 1