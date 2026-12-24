-- materialized='table', gold is rebuilt from silver on every run, so the rates always reflect the latest data
{{config(materialized='table')}}

-- reply rate per manufacturer: out of all the complaints filed against a manufacturer, what percentage got a reply from them.
-- GROUP BY 1 squashes the complaints into one row per manufacturer, so every COUNT() below only counts that manufacturer's rows.
-- COUNT(incident_report_number) counts every complaint filed against the manufacturer, the total.
-- COUNT(company_comments_expanded) only counts the rows where that column isn't NULL, so it counts the complaints
-- the manufacturer replied to, the part.
-- a rate is always the part divided by the total: replies / complaints, the other way around would mean complaints per reply.
-- reason why I multiply by 100.0 first: both COUNT()s are whole numbers, and whole number / whole number drops the decimals,
-- so 35 / 100 would come out as 0, the .0 forces decimal math and the 100 turns it into a percentage, 35 * 100.0 / 100 = 35.00.
-- no inner query needed here, unlike dimension_split in projectA: there I divided by the total of all rows,
-- here each manufacturer's total is its own complaint count, which its row already knows after the GROUP BY.
-- ROUND(..., 2) keeps 2 decimals.

SELECT manufacturer_name, COUNT(incident_report_number) as incident_count, COUNT(company_comments_expanded) as reply_count, ROUND(COUNT(company_comments_expanded)*100.0 / COUNT(incident_report_number), 2) as reply_rate
FROM {{ref ('incident_details_enriched') }}
GROUP BY 1