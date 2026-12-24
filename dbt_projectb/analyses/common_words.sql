-- the most common words across all complaint descriptions, a one-time query I keep here to show how I picked the words for the hazard_keywords seed.
-- analyses never build a table, I run it in Supabase, read the results, and decide which words are hazards.
-- the inner query splits every description into one row per word:
-- LOWER first, so "Fire" and "fire" count as the same word,
-- and '[^a-z]+' cuts on anything that isn't a letter, ^ meaning not and + meaning one or more in a row, so ", " is one single cut.
-- the inner query is named words because PostgreSQL needs a name for every table in a FROM, it only exists while this runs.
-- WHERE word <> '' drops the empty pieces the split leaves when a description starts or ends with punctuation.
-- GROUP BY 1 makes one row per different word, COUNT(*) counts how many times each one shows up,
-- and ORDER BY 2 DESC with LIMIT 1000 gives me the top 1000, most common first.

SELECT word, count(*) as word_count 
FROM (
  SELECT regexp_split_to_table(LOWER(incident_description), '[^a-z]+') as word
  FROM saferproducts_silver.incident_details_enriched
) as words
WHERE word <> ''
GROUP BY 1 
ORDER BY 2 DESC 
LIMIT 5000;