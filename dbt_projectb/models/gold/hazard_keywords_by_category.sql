-- materialized='table', gold is rebuilt from silver on every run
{{config(materialized='table')}}

-- complaints per product category and hazard, read from complaint_hazards, the silver model that matched each description against the hazard_keywords seed.
-- GROUP BY 1, 2 makes one row per category and hazard pair, grouping by the category alone would fail,
-- since a category can have fire, burn and choking complaints, and SQL can't fit 3 hazards in one cell when it squashes that category into one row.
-- that's the rule: every column in the SELECT that isn't inside an aggregate function, like COUNT, SUM, AVG, MIN or MAX, has to be in the GROUP BY.
-- reason why it's COUNT(DISTINCT incident_report_number): one complaint can mention fire and flames in the same description,
-- that's 2 keywords under the same hazard, so 2 rows in silver, but it's still 1 complaint, DISTINCT counts each complaint number only once.
-- complaints with no hazard words show up as a NULL hazard per category, which tells me how many of that category's complaints my list doesn't cover.

SELECT product_category, hazard, count(distinct(incident_report_number)) as incident_count
FROM {{ref('complaint_hazards')}}
GROUP BY 1, 2