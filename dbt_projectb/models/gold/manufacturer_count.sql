-- materialized='table', gold is rebuilt from silver on every run
{{config(materialized='table')}}

-- how many different manufacturers show up across all current complaints, one single row.
-- COUNT(DISTINCT manufacturer_name) counts each name once, no matter how many complaints it has,
-- and complaints with no manufacturer name are NULL, which COUNT skips.
-- heads-up: manufacturer_name is the name as typed in the complaint, so "Acme Inc" and "ACME" count as two,
-- the company ID would give an exact count, but it isn't in silver yet.

SELECT count(distinct(manufacturer_name)) as manufacturer_count
FROM {{ref('incident_details_enriched')}}