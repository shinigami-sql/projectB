-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- average days from the moment the incident happened to the moment it was reported to the CPSC.
-- subtracting a date from a date gives a whole number of days, so for each complaint I get how long the person waited to report it,
-- and AVG gives the equal share across all of them, in one single row.

SELECT AVG(incident_report_date - incident_date) as average_days_incident_to_report
FROM {{ ref('incident_details_enriched')}}