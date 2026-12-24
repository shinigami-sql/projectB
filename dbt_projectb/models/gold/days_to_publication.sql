-- materialized='table', gold is rebuilt from silver on every run
{{ config(materialized='table') }}

-- average days from the moment a complaint is reported to the moment the CPSC publishes it.
-- subtracting a date from a date gives a whole number of days, so for each complaint I get how long it waited,
-- and AVG gives the equal share across all of them, in one single row.
-- by law (Public Law 112-28) a complaint is published on business day 10, or up to day 15 if the manufacturer
-- claims it's materially inaccurate, so a number far above that means complaints sit in the queue longer than the law describes.

SELECT AVG(incident_report_publication_date - incident_report_date) as average_days_to_publication
FROM {{ ref('incident_details_enriched')}}