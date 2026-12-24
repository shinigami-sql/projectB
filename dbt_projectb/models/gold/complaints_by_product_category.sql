-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- complaints per product category: GROUP BY 1 squashes the complaints into one row per category,
-- and COUNT(incident_report_number) counts how many complaints each category has.

SELECT product_category, COUNT(incident_report_number) as incident_count
FROM {{ ref('incident_details_enriched')}}
GROUP BY 1