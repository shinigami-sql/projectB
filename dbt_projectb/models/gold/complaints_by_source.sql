-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- complaints per source: how each complaint reached the CPSC, like a consumer, a Local Government Agency or a Public Safety Entity.
-- GROUP BY 1 squashes the complaints into one row per source,
-- and COUNT(incident_report_number) counts how many complaints each one has.

SELECT source, COUNT(incident_report_number) as incident_count
FROM {{ ref('incident_details_enriched')}}
GROUP BY 1