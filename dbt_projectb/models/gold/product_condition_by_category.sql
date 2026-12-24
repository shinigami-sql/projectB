-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- product condition per category: out of each category's complaints, how many say the product was damaged before the incident,
-- and how many say it was modified before the incident.
-- these two columns are booleans, cast from text in silver, so IS TRUE and IS FALSE work on them.
-- each CASE turns every row into a 1 (true) or a 0 (false), and SUM() adds them up per category,
-- so the result is how many complaints were damaged or modified.
-- reason why SUM() and not COUNT(): COUNT() would count the 0s too, giving the total instead of the trues.
-- the CASE has no ELSE, so an empty answer becomes NULL, and SUM() skips NULLs, so blank answers aren't counted either way.
-- GROUP BY 1 squashes everything into one row per category, and COUNT(incident_report_number) is the category's total complaints.

SELECT product_category,
SUM(CASE WHEN product_damaged_before_incident IS TRUE THEN 1 
WHEN product_damaged_before_incident IS FALSE THEN 0
END) AS product_damaged_before_incident,

SUM(CASE WHEN product_modified_before_incident IS TRUE THEN 1 
WHEN product_modified_before_incident IS FALSE THEN 0
END) AS product_modified_before_incident,

COUNT(incident_report_number) as incident_count

FROM {{ ref('incident_details_enriched')}}
GROUP BY 1