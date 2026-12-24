-- materialized='table', gold is rebuilt on every run
{{ config(materialized='table') }}

-- complaints the CPSC deleted. this one reads from the snapshot, not silver, since silver only keeps the current versions.
-- with invalidate_hard_deletes=True, when a complaint disappears from the source, the snapshot puts a date in its dbt_valid_to.
-- I can't judge it row by row though, reason why is that an edited complaint also has an old row with a date,
-- the difference is that an edited one always keeps one row with dbt_valid_to NULL, its current version, and a deleted one doesn't.
-- so GROUP BY 1 puts all the rows of each complaint together,
-- COUNT(dbt_valid_to) counts only the rows with a date, since COUNT skips NULLs, and COUNT(incident_report_number) counts all the rows.
-- HAVING filters the groups after grouping: if both counts are equal, every row has a date and none is NULL, so the complaint was deleted.
-- HAVING runs before SELECT, so it can't use the aliases, that's why the COUNTs are written again.

SELECT incident_report_number, COUNT(dbt_valid_to) as closed_version_count, COUNT(incident_report_number) as version_count
FROM {{ ref('incident_details_snapshot')}}
GROUP BY 1
HAVING COUNT(dbt_valid_to) = COUNT(incident_report_number)