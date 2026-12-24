-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- victim age groups per product category: how many complaints fall into each age group, in each category.
-- the CASE turns each victim's age into a life-stage group, since the risks change with them:
-- 0-4 babies and toddlers, 5-12 kids, 13-17 teens, 18-64 adults, 65+ seniors.
-- CASE stops at the first WHEN that's true, so each age lands in exactly one group.
-- complaints without an age match no WHEN and there's no ELSE, so they become NULL, their own group.
-- GROUP BY 1, 2 makes one row per category and age group pair, grouping by the category alone would fail,
-- since a category mixes every age group and SQL can't pick one to show on a single row.
-- COUNT(incident_report_number) counts the complaints in each pair.

SELECT product_category,
CASE WHEN victim_age <= 4 THEN '0 - 4'
WHEN victim_age >= 5 AND victim_age <= 12 THEN '5-12'
WHEN victim_age >= 13 AND victim_age <= 17 THEN '13-17'
WHEN victim_age >= 18 AND victim_age <= 64 THEN '18-64'
WHEN victim_age >= 65 THEN '65+'
END AS victim_age_range,
COUNT(incident_report_number) as incident_count
FROM {{ ref('incident_details_enriched')}}
GROUP BY 1, 2