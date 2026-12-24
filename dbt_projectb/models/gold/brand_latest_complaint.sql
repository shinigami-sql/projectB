-- materialized='table', gold is rebuilt from silver on every run, so it always shows the latest complaint per brand
{{config(materialized='table')}}

-- latest complaint per brand: one row per brand, with the newest complaint filed against it.
-- the inner query, ranked_complaints, grabs every complaint with its brand, report number and the date it was filed,
-- and ROW_NUMBER() ranks the complaints inside each brand:
-- PARTITION BY product_brand_name makes a separate list for each brand, with its own ranking, separate from the others,
-- ORDER BY incident_report_date DESC ranks each list by filing date, so 1 is the brand's latest complaint.
-- ROW_NUMBER() instead of RANK() because dates have no time, two complaints filed the same day would both get 1 with RANK(),
-- ROW_NUMBER() always counts 1, 2, 3, so only one row per brand gets 1.
-- latest_complaints_ranked is the alias of that row number column, ranked_complaints is the alias of the whole inner query.
-- reason why it's wrapped: in a single query SQL runs FROM, then WHERE, then SELECT,
-- and ROW_NUMBER() is calculated during the SELECT, so a WHERE in the same query would run before the row number exists.
-- the outer SELECT * FROM reads the finished inner query, where latest_complaints_ranked is now a regular column,
-- so its WHERE can keep only rank 1, the latest complaint per brand.

SELECT * FROM (SELECT product_brand_name, incident_report_number, incident_report_date,
ROW_NUMBER() OVER (PARTITION BY product_brand_name ORDER BY incident_report_date DESC ) as latest_complaints_ranked
FROM {{ref ('incident_details_enriched') }} ) as ranked_complaints
WHERE latest_complaints_ranked = 1