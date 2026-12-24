-- materialized='table', dbt drops and rebuilds silver on every run so it always matches the current data
{{config(materialized='table')}}

SELECT product_brand_name, COUNT(incident_report_number) as incident_count,
RANK() OVER (ORDER BY COUNT(incident_report_number) DESC)
FROM {{ref ('incident_details_enriched') }}
GROUP BY 1