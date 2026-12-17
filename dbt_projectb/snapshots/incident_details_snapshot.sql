{% snapshot incident_details_snapshot %} -- the snapshot block starts here, incident_details_snapshot is the table's name and the name silver's ref() uses

-- unique_key is the column that identifies each row, so dbt can match every incident_report_id in raw to its versions in the snapshot.
-- incident_report_id is used over incident_report_number, since the number is just the date, a code and the ID combined.
-- strategy='check' tells dbt to spot changes by comparing column values, since the raw tables have no "last updated" column.
-- check_cols='all' means every column gets compared, if any value changes, the old version gets a date in dbt_valid_to
-- and a new current version is added with dbt_valid_to as NULL.
-- invalidate_hard_deletes=True handles deletions, if an incident_report_id disappears from raw, its current version gets closed with the run's date,
-- without it, a deleted complaint would stay current forever.
-- the schema it's stored in, saferproducts_snapshots, is set once in dbt_project.yml for every snapshot.

{{
	config(
		unique_key='incident_report_id',
		strategy='check',
		check_cols='all',
		invalidate_hard_deletes=True)
}}

-- dbt_utils.star writes out every column of the raw incident_details table, except id and upload_timestamp.
-- reason why: on every load, the truncate keeps the SERIAL counter going so id gets a new number, and upload_timestamp gets the load's time,
-- if the snapshot compared them, check_cols='all' would see a "change" on every row, every day, and fill the history with fake versions,
-- so the snapshot only compares the real data columns, and a new version only shows up when the CPSC actually changes something.

-- only rows with an incident_report_id get into the snapshot, since it's the unique_key,
-- a row without it can't be tracked, dbt has no way to match it to its versions on the next run.
-- the source is the CPSC's, so I don't control it, but this way a bad row never reaches silver,
-- every other column keeps its nulls, those are real data, like a complaint the manufacturer never replied to.

SELECT {{ dbt_utils.star(from=source('raw', 'incident_details'), except=['id', 'upload_timestamp']) }}
FROM {{ source('raw', 'incident_details') }} -- takes everything from the raw incident_details table, one of the sources dbt didn't build, the Python ETL loads it
WHERE incident_report_id IS NOT NULL

{% endsnapshot %} -- the snapshot block ends here