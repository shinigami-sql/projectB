-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- complaints per month and year, based on the date the complaint was reported.
-- GROUP BY 1, 2, 3 makes one row per month and year pair, without the year, January 2015 and January 2020 would get squashed together.
-- the month number is in the GROUP BY too, even though it always matches its month, reason why is that SQL doesn't know that,
-- and every column that isn't inside the COUNT has to be grouped.
-- I keep reported_month_number because month names sort alphabetically (April, August, December...),
-- so to order the trend by calendar, I sort by the year and then the month number.
-- COUNT(incident_report_number) counts how many complaints each month had.

SELECT reported_month, reported_month_number, reported_year, COUNT(incident_report_number) as incident_count
FROM {{ ref('incident_details_enriched')}}
GROUP BY 1, 2, 3