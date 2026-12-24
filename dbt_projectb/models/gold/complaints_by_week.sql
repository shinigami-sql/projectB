-- materialized='table', gold is rebuilt from silver on every run
{{config(materialized='table')}}

-- complaints per week and year, based on the date the complaint was filed, same as complaints_by_month.
-- reported_week_of_year counts weeks from January 1 ('WW'), so a week never crosses into another year,
-- and with reported_year next to it each week is unique, week 1 of 2025 and week 1 of 2026 stay apart.
-- GROUP BY 1, 2 makes one row per week and year pair, without the year every week 1 would get squashed together.
-- COUNT(incident_report_number) counts how many complaints each week had.
-- week 53 is only the last 1 or 2 days of December, so its count always looks small.

SELECT reported_week_of_year, reported_year, count(incident_report_number) as incident_count
FROM {{ref('incident_details_enriched')}}
GROUP BY 1, 2