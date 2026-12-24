-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- product age at the incident, per product category, two ways:
-- incident_date - product_manufactured_date is how old the product itself was when the incident happened,
-- incident_date - product_purchased_date is how long the customer had it before the incident happened.
-- in PostgreSQL, date minus date gives a whole number of days, so both results are in days.
-- the subtraction runs first, for every complaint, then AVG() averages those results,
-- AVG() is the equal share: add up every complaint's days, divide by how many complaints, one number per category.
-- complaints missing a date give NULL, and AVG() skips NULLs, so they don't pull the average down.
-- GROUP BY 1 squashes everything into one row per category, ROUND(..., 2) keeps 2 decimals.

SELECT product_category,
ROUND(AVG(incident_date - product_manufactured_date), 2) as avg_product_age_days,
ROUND(AVG(incident_date - product_purchased_date), 2) as avg_days_owned
FROM {{ ref('incident_details_enriched') }}
GROUP BY 1