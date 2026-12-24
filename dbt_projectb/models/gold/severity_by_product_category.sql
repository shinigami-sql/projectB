-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- severity per product category: how bad the harm was in each category, like kids toys with 5 deaths and 6 injuries.
-- GROUP BY 1, 2 squashes the complaints into one row per category and severity pair,
-- and COUNT(incident_report_number) counts how many complaints have that pair.

SELECT product_category, severity, COUNT(incident_report_number) as incident_count
FROM {{ ref('incident_details_enriched')}}
GROUP BY 1, 2