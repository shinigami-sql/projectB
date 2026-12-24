-- materialized='table', gold is rebuilt from silver on every run
{{config(materialized='table')}}

-- complaints per year, based on the date the complaint was filed, same as complaints_by_month and complaints_by_week.
-- GROUP BY 1 squashes the complaints into one row per year,
-- and COUNT(incident_report_number) counts how many complaints each year had.
-- the current year is still in progress, so its count only covers the days so far.

SELECT reported_year, count(incident_report_number) as incident_count
FROM {{ref('incident_details_enriched')}}
GROUP BY 1