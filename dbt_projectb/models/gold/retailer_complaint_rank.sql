-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- retailers ranked by complaints: the retailer is the store that sold the product, the manufacturer is the company that built it.
-- GROUP BY 1 squashes the complaints into one row per retailer, and COUNT(incident_report_number) counts each retailer's complaints.
-- RANK() hands out places, and OVER (ORDER BY ... DESC) ranks by complaint count, most complaints gets rank 1.
-- no PARTITION BY, because I want one ranking across all retailers,
-- partitioning by retailer would leave each retailer alone in its own group, so every row would be rank 1.

SELECT retail_company_name, COUNT(incident_report_number) as incident_count,
RANK() OVER (ORDER BY COUNT(incident_report_number) DESC)
FROM {{ ref('incident_details_enriched')}}
GROUP BY 1