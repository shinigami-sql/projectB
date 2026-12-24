-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- complaints per victim gender: GROUP BY 1 squashes the complaints into one row per gender (Female, Male, Unknown),
-- and COUNT(incident_report_number) counts how many complaints each one has.

SELECT victim_gender, COUNT(incident_report_number) as incident_count
FROM {{ ref('incident_details_enriched')}}
GROUP BY 1