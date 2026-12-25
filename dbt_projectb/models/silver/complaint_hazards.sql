-- materialized='table', dbt drops and rebuilds it on every run so it always matches the current complaints and the current seed
-- pre_hook runs SQL right before dbt builds this model. Supabase cancels any query that runs over 2 minutes,
-- and matching every complaint against every keyword takes longer than that, reason why I raise the limit to 10 minutes here.
-- SET LOCAL only lasts until this model's transaction ends, so every other model keeps the normal 2 minute limit.
{{config(materialized='table', pre_hook="SET LOCAL statement_timeout = '10min'")}}

-- one row per complaint and hazard keyword it mentions, so the gold models can count hazards by brand and by category.
-- it reads from incident_details_enriched, which already has only the current complaints, and from the hazard_keywords seed,
-- the CSV I built from analyses/common_words.sql, where each keyword is mapped to the hazard it belongs to, like flames and smoke to fire.
-- ref() on both tells dbt to build enriched and load the seed before this model.

-- the LEFT JOIN is the loop: it pairs every complaint with every keyword, and the ON checks each pair.
-- if the description contains the keyword, the pair stays as a row, if not, it's thrown away.
-- a complaint with no hazard words at all still stays, since it's a LEFT JOIN, with keyword and hazard as NULL,
-- which tells me how many complaints my list doesn't cover.

-- the ON can't use = because a whole description never equals a single word, so I check if it contains it instead.
-- ~* is the case-insensitive regex match operator, the regex version of ILIKE, reason why I use it instead of ILIKE:
-- '%burn%' would also match burner or auburn, and \m and \M only work with regex, \m marks where a word starts and \M where it ends,
-- so \mburn\M matches burn alone and nothing else.
-- the keyword is a column, so it can't go inside the quotes or SQL would search for the letters of its name,
-- so I concatenate with ||: the quotes hold the \m and \M, and the column's value goes between them.
-- the || doesn't do the iterating, the LEFT JOIN does, but it's what allows the ON to iterate through the keyword column's values,
-- building a new pattern on each pair: \mfire\M, \msmoke\M and so on.
-- the parentheses make the || build the pattern first, before ~* uses it.

-- heads-up for gold: a complaint that says fire and flames gives 2 rows, both with hazard fire,
-- so the gold models count with COUNT(DISTINCT incident_report_number) or that complaint counts twice.

SELECT ide.incident_report_number, ide.product_brand_name, ide.product_category, hkd.keyword, hkd.hazard
FROM {{ref('incident_details_enriched')}} as ide
LEFT JOIN {{ref('hazard_keywords')}} as hkd
ON ide.incident_description ~* ('\m' || hkd.keyword || '\M')