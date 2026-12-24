-- materialized='table', dbt drops and rebuilds silver on every run so it always matches the current data
{{ config(materialized='table') }}

SELECT incident_report_number, incident_report_id, 

-- OData v2 sends dates as text like '/Date(1299801600000)/', milliseconds since the Unix epoch (January 1, 1970),
-- substring pulls out the digits, ::BIGINT turns them into a number, /1000 turns milliseconds into seconds,
-- to_timestamp turns the seconds into a timestamp, and ::DATE keeps only the date, same conversion for every date column below

to_timestamp(substring(incident_report_date FROM '\d+')::BIGINT/1000)::DATE AS incident_report_date,
TRIM(TO_CHAR(to_timestamp(substring(incident_report_date FROM '\d+')::BIGINT/1000), 'Day')) as reported_day_of_week,
TO_CHAR(to_timestamp(substring(incident_report_date FROM '\d+')::BIGINT/1000), 'YYYY')::INTEGER as reported_year,
TO_CHAR(to_timestamp(substring(incident_report_date FROM '\d+')::BIGINT/1000), 'WW')::INTEGER as reported_week_of_year,
TRIM(TO_CHAR(to_timestamp(substring(incident_report_date FROM '\d+')::BIGINT/1000), 'Month')) as reported_month,
TO_CHAR(to_timestamp(substring(incident_report_date FROM '\d+')::BIGINT/1000), 'MM')::INTEGER as reported_month_number,

to_timestamp(substring(incident_report_publication_date FROM '\d+')::BIGINT/1000)::DATE AS incident_report_publication_date,
TRIM(TO_CHAR(to_timestamp(substring(incident_report_publication_date FROM '\d+')::BIGINT/1000), 'Day')) as published_day_of_week,
TO_CHAR(to_timestamp(substring(incident_report_publication_date FROM '\d+')::BIGINT/1000), 'YYYY')::INTEGER as published_year,
TO_CHAR(to_timestamp(substring(incident_report_publication_date FROM '\d+')::BIGINT/1000), 'WW')::INTEGER as published_week_of_year,
TRIM(TO_CHAR(to_timestamp(substring(incident_report_publication_date FROM '\d+')::BIGINT/1000), 'Month')) as published_month,
TO_CHAR(to_timestamp(substring(incident_report_publication_date FROM '\d+')::BIGINT/1000), 'MM')::INTEGER as published_month_number,

source_type_public_name AS source,

to_timestamp(substring(manufacturer_notification_date FROM '\d+')::BIGINT/1000)::DATE AS manufacturer_notification_date,
TRIM(TO_CHAR(to_timestamp(substring(manufacturer_notification_date FROM '\d+')::BIGINT/1000), 'Day')) as manufacturer_notified_day_of_week,
TO_CHAR(to_timestamp(substring(manufacturer_notification_date FROM '\d+')::BIGINT/1000), 'YYYY')::INTEGER as manufacturer_notified_year,
TO_CHAR(to_timestamp(substring(manufacturer_notification_date FROM '\d+')::BIGINT/1000), 'WW')::INTEGER as manufacturer_notified_week_of_year,
TRIM(TO_CHAR(to_timestamp(substring(manufacturer_notification_date FROM '\d+')::BIGINT/1000), 'Month')) as manufacturer_notified_month,
TO_CHAR(to_timestamp(substring(manufacturer_notification_date FROM '\d+')::BIGINT/1000), 'MM')::INTEGER as manufacturer_notified_month_number,

to_timestamp(substring(incident_date FROM '\d+')::BIGINT/1000)::DATE AS incident_date,
TRIM(TO_CHAR(to_timestamp(substring(incident_date FROM '\d+')::BIGINT/1000), 'Day')) as incident_day_of_week,
TO_CHAR(to_timestamp(substring(incident_date FROM '\d+')::BIGINT/1000), 'YYYY')::INTEGER as incident_year,
TO_CHAR(to_timestamp(substring(incident_date FROM '\d+')::BIGINT/1000), 'WW')::INTEGER as incident_week_of_year,
TRIM(TO_CHAR(to_timestamp(substring(incident_date FROM '\d+')::BIGINT/1000), 'Month')) as incident_month,
TO_CHAR(to_timestamp(substring(incident_date FROM '\d+')::BIGINT/1000), 'MM')::INTEGER as incident_month_number,

incident_product_description,
incident_description,
company_comments_expanded,
locale_public_name AS incident_location,
product_category_public_name AS product_category,
product_manufacturer_name AS manufacturer_name,
city_name as manufacturer_city,
state_province as manufacturer_state,
zip_code as manufacturer_zipcode, 

to_timestamp(substring(product_manufactured_date FROM '\d+')::BIGINT/1000)::DATE AS product_manufactured_date,
TRIM(TO_CHAR(to_timestamp(substring(product_manufactured_date FROM '\d+')::BIGINT/1000), 'Day')) AS manufactured_day_of_week,
TO_CHAR(to_timestamp(substring(product_manufactured_date FROM '\d+')::BIGINT/1000), 'YYYY')::INTEGER as manufactured_year,
TO_CHAR(to_timestamp(substring(product_manufactured_date FROM '\d+')::BIGINT/1000), 'WW')::INTEGER as manufactured_week_of_year,
TRIM(TO_CHAR(to_timestamp(substring(product_manufactured_date FROM '\d+')::BIGINT/1000), 'Month')) as manufactured_month,
TO_CHAR(to_timestamp(substring(product_manufactured_date FROM '\d+')::BIGINT/1000), 'MM')::INTEGER as manufactured_month_number,

product_retail_company_name AS retail_company_name,

to_timestamp(substring(product_purchased_date FROM '\d+')::BIGINT/1000)::DATE AS product_purchased_date,
TRIM(TO_CHAR(to_timestamp(substring(product_purchased_date FROM '\d+')::BIGINT/1000), 'Day')) as purchased_day_of_week,
TO_CHAR(to_timestamp(substring(product_purchased_date FROM '\d+')::BIGINT/1000), 'YYYY')::INTEGER as purchased_year,
TO_CHAR(to_timestamp(substring(product_purchased_date FROM '\d+')::BIGINT/1000), 'WW')::INTEGER as purchased_week_of_year,
TRIM(TO_CHAR(to_timestamp(substring(product_purchased_date FROM '\d+')::BIGINT/1000), 'Month')) as purchased_month,
TO_CHAR(to_timestamp(substring(product_purchased_date FROM '\d+')::BIGINT/1000), 'MM')::INTEGER as purchased_month_number,

product_brand_name,
product_model_name,
product_upc_code,
user_still_has_product::BOOLEAN,
product_damaged_before_incident::BOOLEAN,
product_modified_before_incident::BOOLEAN,
user_contacted_manufacturer::BOOLEAN,
user_plans_to_contact_manufacturer::BOOLEAN,
answer_explanation as reporter_manufacturer_communication, 
severity_type_public_name AS severity,
CASE WHEN relationship_type_public_name = 'Self' THEN 'Self'
WHEN relationship_type_public_name = 'My Child' THEN 'Child'
WHEN relationship_type_public_name = 'My Parent' THEN 'Parent'
WHEN relationship_type_public_name = 'My Spouse' THEN 'Spouse'
WHEN relationship_type_public_name = 'My friend / Neighbor / Co-worker' THEN 'Friend, Neighbor or Co-worker'
WHEN relationship_type_public_name = 'My Client, Patient, Student, Etc. (professional relationship)' THEN 'Professional Relationship'
ELSE relationship_type_public_name END AS victim_relationship_to_reporter,
sex_public_name AS victim_gender,
victim_age_in_months::INTEGER/12 AS victim_age
FROM {{ref('incident_details_snapshot')}} as ids

-- how SQL runs this query: it doesn't follow the order I wrote it in.
-- first it takes the base table (FROM), then each LEFT JOIN glues its columns on, one after the other, in the order written.
-- then the WHERE goes through that big glued table and keeps or drops whole rows, each row being one base table row with its lookups attached.
-- only at the end the SELECT picks the columns I want and arranges them in my order.

-- silver is built from the snapshots, which handle SCD Type 2: when a value changes, the snapshot keeps the old version and adds the new one.
-- dbt_valid_from and dbt_valid_to mark when each version was valid, so I only pull the currently valid version, the one where dbt_valid_to IS NULL.

-- the lookups (LEFT JOIN) get that check inside their ON with an AND.
-- if I have incident #5 with source_type_id 3, and the CPSC deleted source type 3 for some reason, the snapshot only has an old version of it left.
-- in the LEFT JOIN's ON, the AND checks both conditions: source_type_id matches, but dbt_valid_to IS NULL doesn't, so the AND returns false.
-- that old row doesn't count as a match, and since a LEFT JOIN keeps the incident when nothing matches, incident #5 stays with source as NULL.

-- the WHERE at the bottom only checks the base table's dbt_valid_to (incident_details_snapshot).
-- if there is a row in the base table with a value that is no longer valid on the snapshot, it is replaced with its latest version,
-- but if there's no other row on the snapshot, and only the one with a dbt_valid_to date exists, then that whole row is dropped.

-- reason why the lookups' check stays in the LEFT JOIN: the nature of a LEFT JOIN is to keep things, so the incident stays with NULLs.
-- if I had left it on the WHERE, it would've dropped the row based on the LEFT JOIN's dbt_valid_to with a date,
-- rather than the base table's dbt_valid_to with a date, behaving like an INNER JOIN.

-- what I'm trying to say here is, if a row is dropped, it should only be because the base table's own dbt_valid_to has a date,
-- checked in the WHERE, never because a LEFT JOIN lookup's dbt_valid_to has a date.

LEFT JOIN {{ref('source_types_snapshot')}} as sots on ids.source_type_id = sots.source_type_id AND sots.dbt_valid_to IS NULL
LEFT JOIN {{ref('locales_snapshot')}} as ls on ids.locale_id = ls.locale_id AND ls.dbt_valid_to IS NULL
LEFT JOIN {{ref('product_categories_snapshot')}} as pcs on ids.product_category_id = pcs.product_category_id AND pcs.dbt_valid_to IS NULL
LEFT JOIN {{ref('company_details_snapshot')}} as cds on ids.product_manufacturer_company_id = cds.company_id AND cds.dbt_valid_to IS NULL
LEFT JOIN {{ref('severity_types_snapshot')}} as sets on ids.severity_type_id = sets.severity_type_id AND sets.dbt_valid_to IS NULL
LEFT JOIN {{ref('relationship_types_snapshot')}} as rts on ids.relationship_type_id = rts.relationship_type_id AND rts.dbt_valid_to IS NULL
LEFT JOIN {{ref('sexes_snapshot')}} as ss on ids.victim_gender_id = ss.sex_id AND ss.dbt_valid_to IS NULL

WHERE ids.dbt_valid_to IS NULL