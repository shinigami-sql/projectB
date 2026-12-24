-- materialized='table', gold is rebuilt on every run
{{ config(materialized='table') }}

-- complaints the CPSC edited: still in the database, but with more than one version.
-- this one reads from the snapshot, not silver, since silver only keeps the current versions.
-- when a complaint changes, the snapshot closes the old version with a date in dbt_valid_to, and adds the new one with dbt_valid_to NULL.
-- GROUP BY 1 puts all the rows of each complaint together,
-- COUNT(dbt_valid_to) counts only the closed versions, since COUNT skips NULLs, and COUNT(incident_report_number) counts all the versions.
-- HAVING keeps a complaint only if both checks are true:
-- at least 1 closed version, reason why is that a never-edited complaint has 0 closed and 1 total, and it also passes the second check,
-- and total minus closed equals 1, meaning exactly one current version is left, a deleted complaint has none, so it's dropped.
-- for example: never edited 0 closed / 1 total → dropped, edited 1 closed / 2 total → kept, deleted 1 closed / 1 total → dropped.
-- HAVING runs before SELECT, so it can't use the aliases, that's why the COUNTs are written again.

SELECT incident_report_number, count(dbt_valid_to) as closed_version_count, COUNT(incident_report_number) as version_count
FROM {{ ref('incident_details_snapshot')}}
GROUP BY 1
HAVING count(dbt_valid_to) >= 1 AND count(incident_report_number) - count(dbt_valid_to) = 1