-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- complaints per victim relationship: who the victim was to the person filing the report, like Self, Child or Parent.
-- GROUP BY 1 squashes the complaints into one row per relationship,
-- and COUNT(incident_report_number) counts how many complaints each one has.

SELECT victim_relationship_to_reporter, COUNT(incident_report_number) as incident_count
FROM {{ ref('incident_details_enriched')}}
GROUP BY 1