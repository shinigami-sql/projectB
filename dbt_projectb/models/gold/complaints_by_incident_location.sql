-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- complaints per incident location: the kind of place where the incident happened.
-- GROUP BY 1 squashes the complaints into one row per location,
-- and COUNT(incident_report_number) counts how many complaints each one has.

SELECT incident_location, COUNT(incident_report_number) as incident_count
FROM {{ ref('incident_details_enriched')}}
GROUP BY 1