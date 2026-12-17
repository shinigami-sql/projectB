{% snapshot relationship_types_snapshot %} -- the snapshot block starts here, relationship_types_snapshot is the table's name and the name silver's ref() uses

-- unique_key is the column that identifies each row, so dbt can match every relationship_type_id in raw to its versions in the snapshot.
-- strategy='check' tells dbt to spot changes by comparing column values, since the raw tables have no "last updated" column.
-- check_cols='all' means every column gets compared, if any value changes, the old version gets a date in dbt_valid_to
-- and a new current version is added with dbt_valid_to as NULL.
-- invalidate_hard_deletes=True handles deletions, if a relationship_type_id disappears from raw, its current version gets closed with the run's date,
-- without it, a deleted row would stay current forever.
-- the schema it's stored in, saferproducts_snapshots, is set once in dbt_project.yml for every snapshot.

{{
	config(
		unique_key='relationship_type_id',
		strategy='check',
		check_cols='all',
		invalidate_hard_deletes=True)
}}

-- dbt_utils.star writes out every column of the raw relationship_types table, except id and upload_timestamp.
-- reason why: on every load, the truncate keeps the SERIAL counter going so id gets a new number, and upload_timestamp gets the load's time,
-- if the snapshot compared them, check_cols='all' would see a "change" on every row, every day, and fill the history with fake versions,
-- so the snapshot only compares the real data columns, and a new version only shows up when the CPSC actually changes something.

-- only rows with a relationship_type_id get into the snapshot, since it's the unique_key,
-- a row without it can't be tracked, dbt has no way to match it to its versions on the next run.
-- the source is the CPSC's, so I don't control it, but this way a bad row never reaches silver,
-- every other column keeps its nulls, those are real data, like a relationship_type_id that has no relationship_type_public_name.

SELECT {{ dbt_utils.star(from=source('raw', 'relationship_types'), except=['id', 'upload_timestamp']) }} 
FROM {{ source('raw', 'relationship_types') }} -- takes everything from the raw relationship_types table, one of the sources dbt didn't build, the Python ETL loads it
WHERE relationship_type_id IS NOT NULL 

{% endsnapshot %} -- the snapshot block ends here