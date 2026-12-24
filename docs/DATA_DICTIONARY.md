# Data Dictionary

How a complaint gets from being filed to being public, and why every number here means "what was reported", not "what was proven", is explained in [ABOUT_THE_DATA.md](ABOUT_THE_DATA.md).

## raw (saferproducts_raw)

8 tables loaded every day by the ETL (`main.py`) from the SaferProducts API: `incident_details`, `company_details`, `source_types`, `severity_types`, `relationship_types`, `product_categories`, `locales` and `sexes`. The columns follow the CPSC's own fields, with these changes from the ETL:

- Columns not used in this project were dropped.
- Every column name was converted to snake_case.
- ID columns were converted to whole numbers (Int64).
- Each table gets two extra columns: `id`, a SERIAL row number, and `upload_timestamp`, when the row was loaded.
- Every load truncates the table first, so raw always holds only the latest copy of the CPSC's data.
- Dates arrive as OData text, like `/Date(1299801600000)/`, milliseconds since January 1, 1970. Silver converts them.

## snapshots (saferproducts_snapshots)

One snapshot per raw table, keeping the history raw throws away on every truncate (SCD Type 2). Each snapshot has the raw table's columns, except `id` and `upload_timestamp`, plus the columns dbt adds:

| Column | Type | Description | Possible values |
|--------|------|-------------|-----------------|
| `dbt_scd_id` | text | Unique ID of each version of a row. | A hash |
| `dbt_updated_at` | timestamp | When dbt recorded this version. | Any timestamp |
| `dbt_valid_from` | timestamp | When this version became valid. | Any timestamp |
| `dbt_valid_to` | timestamp | When this version stopped being valid. `NULL` means it's the current version. | Any timestamp, or `NULL` |

| Snapshot | Unique key |
|----------|------------|
| `incident_details_snapshot` | `incident_report_id` |
| `company_details_snapshot` | `company_id` |
| `source_types_snapshot` | `source_type_id` |
| `severity_types_snapshot` | `severity_type_id` |
| `relationship_types_snapshot` | `relationship_type_id` |
| `product_categories_snapshot` | `product_category_id` |
| `locales_snapshot` | `locale_id` |
| `sexes_snapshot` | `sex_id` |

### Notes

- Strategy `check` with `check_cols='all'`: a new version is created whenever any column changes.
- `id` and `upload_timestamp` are left out because they change on every load, and would create a fake new version every day.
- `invalidate_hard_deletes=True`: when a row disappears from the CPSC's data, its current version gets a date in `dbt_valid_to`. That's how `deleted_complaints` finds complaints the CPSC removed.
- An edited complaint has one row with `dbt_valid_to` `NULL` plus older closed rows. A deleted one has only closed rows.

## seeds (saferproducts_seeds)

### hazard_keywords

The hazard words I picked from the most common words in the complaint descriptions (`analyses/common_words.sql`), each mapped to the hazard it belongs to. One row = one keyword. 115 keywords in 20 hazards.

| Column | Type | Description | Possible values |
|--------|------|-------------|-----------------|
| `keyword` | text | The exact word searched for in each description, as a whole word. | e.g. `fire`, `flames`, `burned` |
| `hazard` | text | The hazard group the keyword belongs to. | `fire`, `burn`, `overheating`, `explosion`, `shatter`, `electrical`, `carbon_monoxide`, `choking`, `ingestion`, `suffocation`, `entrapment`, `laceration`, `amputation`, `fall`, `crush`, `impact_injury`, `chemical`, `mold`, `skin_reaction`, `death` |

### Notes

- Words that are usually normal words were left out, like `burner`, `gas`, `leak`, `lead`, `dead` and `died` (often "the battery died").
- `death` counts complaints that mention death, not confirmed deaths: `fatal` often appears as a warning, like "this could have been fatal".

## silver (saferproducts_silver)

### incident_details_enriched

The cleaned version of the complaints, and the table most gold models read from. One row = one current complaint. Built from the snapshots, keeping only current versions (`dbt_valid_to IS NULL`), with the 7 lookup snapshots joined in to turn IDs into readable names. Dates are converted from OData text and broken down into parts for grouping.

| Column | Type | Description | Possible values |
|--------|------|-------------|-----------------|
| `incident_report_number` | text | The complaint's public report number. | Unique per complaint |
| `incident_report_id` | integer | The complaint's internal ID, and the snapshot's unique key. | Unique per complaint |
| `incident_report_date` | date | When the complaint was filed with the CPSC. | Any date |
| `reported_day_of_week` | text | Day name of `incident_report_date`. | `Monday` to `Sunday` |
| `reported_year` | integer | Year of `incident_report_date`. | e.g. `2026` |
| `reported_week_of_year` | integer | Week number of `incident_report_date` inside its year. | 1 to 53 |
| `reported_month` | text | Month name of `incident_report_date`. | `January` to `December` |
| `reported_month_number` | integer | Month number of `incident_report_date`, for sorting. | 1 to 12 |
| `incident_report_publication_date` | date | When the complaint was published on SaferProducts.gov. | Any date, on or after `incident_report_date` |
| `published_day_of_week` | text | Day name of `incident_report_publication_date`. | `Monday` to `Sunday` |
| `published_year` | integer | Year of `incident_report_publication_date`. | e.g. `2026` |
| `published_week_of_year` | integer | Week number of `incident_report_publication_date` inside its year. | 1 to 53 |
| `published_month` | text | Month name of `incident_report_publication_date`. | `January` to `December` |
| `published_month_number` | integer | Month number of `incident_report_publication_date`, for sorting. | 1 to 12 |
| `source` | text | How the complaint reached the CPSC. | `Consumer`, `Health Care Professional`, `Public Safety Entity`, `Child Service Provider`, `Medical Examiner and Coroner`, `Death Certificates`, `Local Government Agency`, `State Government Agency`, `Federal Government Agency`, `Government Referral (data from old system)`, `NHTSA / FARS`, `CPSC Staff`, `Industry`, `Section 102`, `Section 15 (b)`, `Clips / News`, `Online News Sources`, `Universal Clipping Service`, `Other Clipping Service`, `Other`, `Unspecified` |
| `manufacturer_notification_date` | date | When the CPSC sent the complaint to the manufacturer. | Any date |
| `manufacturer_notified_day_of_week` | text | Day name of `manufacturer_notification_date`. | `Monday` to `Sunday` |
| `manufacturer_notified_year` | integer | Year of `manufacturer_notification_date`. | e.g. `2026` |
| `manufacturer_notified_week_of_year` | integer | Week number of `manufacturer_notification_date` inside its year. | 1 to 53 |
| `manufacturer_notified_month` | text | Month name of `manufacturer_notification_date`. | `January` to `December` |
| `manufacturer_notified_month_number` | integer | Month number of `manufacturer_notification_date`, for sorting. | 1 to 12 |
| `incident_date` | date | When the incident happened. | Any date |
| `incident_day_of_week` | text | Day name of `incident_date`. | `Monday` to `Sunday` |
| `incident_year` | integer | Year of `incident_date`. | e.g. `2026` |
| `incident_week_of_year` | integer | Week number of `incident_date` inside its year. | 1 to 53 |
| `incident_month` | text | Month name of `incident_date`. | `January` to `December` |
| `incident_month_number` | integer | Month number of `incident_date`, for sorting. | 1 to 12 |
| `incident_product_description` | text | The product as described by the reporter. | Free text |
| `incident_description` | text | What happened, in the reporter's words. Used by `complaint_hazards` to find hazard words. | Free text |
| `company_comments_expanded` | text | The manufacturer's published reply. `NULL` when they didn't reply. | Free text, or `NULL` |
| `incident_location` | text | The kind of place where the incident happened. | `Home/Apartment/Condominium`, `Mobile/Manufactured Home`, `Farm/Ranch`, `School`, `Place of Recreation or Sports`, `Street or Highway`, `Industrial`, `Other Public Property/Office`, `Other`, `Unspecified` |
| `product_category` | text | The product's category. | CPSC category names |
| `manufacturer_name` | text | The manufacturer's name as typed in the complaint. | Free text |
| `manufacturer_city` | text | The linked company's city. `NULL` when the complaint has no linked company. | Any city, or `NULL` |
| `manufacturer_state` | text | The linked company's state or province. `NULL` when the complaint has no linked company. | Any state or province, or `NULL` |
| `manufacturer_zipcode` | text | The linked company's zip code. `NULL` when the complaint has no linked company. | Any zip code, or `NULL` |
| `product_manufactured_date` | date | When the product was made. | Any date, or `NULL` |
| `manufactured_day_of_week` | text | Day name of `product_manufactured_date`. | `Monday` to `Sunday` |
| `manufactured_year` | integer | Year of `product_manufactured_date`. | e.g. `2020` |
| `manufactured_week_of_year` | integer | Week number of `product_manufactured_date` inside its year. | 1 to 53 |
| `manufactured_month` | text | Month name of `product_manufactured_date`. | `January` to `December` |
| `manufactured_month_number` | integer | Month number of `product_manufactured_date`, for sorting. | 1 to 12 |
| `retail_company_name` | text | Where the product was bought. | Free text |
| `product_purchased_date` | date | When the product was bought. | Any date, or `NULL` |
| `purchased_day_of_week` | text | Day name of `product_purchased_date`. | `Monday` to `Sunday` |
| `purchased_year` | integer | Year of `product_purchased_date`. | e.g. `2020` |
| `purchased_week_of_year` | integer | Week number of `product_purchased_date` inside its year. | 1 to 53 |
| `purchased_month` | text | Month name of `product_purchased_date`. | `January` to `December` |
| `purchased_month_number` | integer | Month number of `product_purchased_date`, for sorting. | 1 to 12 |
| `product_brand_name` | text | The product's brand. | Free text |
| `product_model_name` | text | The product's model. | Free text |
| `product_upc_code` | text | The product's UPC barcode number. | Free text |
| `user_still_has_product` | boolean | Whether the reporter still has the product. | `true`, `false` |
| `product_damaged_before_incident` | boolean | Whether the product was damaged before the incident. | `true`, `false` |
| `product_modified_before_incident` | boolean | Whether the product was modified before the incident. | `true`, `false` |
| `user_contacted_manufacturer` | boolean | Whether the reporter contacted the manufacturer. | `true`, `false` |
| `user_plans_to_contact_manufacturer` | boolean | Whether the reporter plans to contact the manufacturer. | `true`, `false` |
| `reporter_manufacturer_communication` | text | The reporter's explanation of their contact with the manufacturer. | Free text |
| `severity` | text | How serious the incident was. | `Death`, `Hospital Admission`, `Emergency Department Treatment Received`, `Seen by Medical Professional`, `First Aid Received by Non-Medical Professional`, `No First Aid or Medical Attention Received`, `Injury`, `Level of care not known`, `Incident, No Injury`, `No Incident, No Injury`, `Unspecified` |
| `victim_relationship_to_reporter` | text | Who the victim was to the person filing the report. | `Unspecified`, `Self`, `Child`, `Parent`, `Spouse`, `Other Relative`, `Friend, Neighbor or Co-worker`, `Professional Relationship`, `No Relationship` |
| `victim_gender` | text | The victim's gender. | `Female`, `Male`, `Unknown` |
| `victim_age` | integer | The victim's age in completed years, from the CPSC's age in months. | Whole numbers from 0 |

### Notes

- The 7 lookups are LEFT JOINs with their `dbt_valid_to IS NULL` check inside the `ON`, so a complaint whose lookup value was removed by the CPSC stays, with that column `NULL`. Only the complaint's own `dbt_valid_to` can drop it.
- `manufacturer_city`, `manufacturer_state` and `manufacturer_zipcode` come from `company_details`. When a complaint isn't linked to a company, they're `NULL`, even if `manufacturer_name` was typed in.
- The `_year`, `_week_of_year` and `_month_number` columns are cast to integer so they sort as numbers. The `_month_number` columns are there because month names sort alphabetically, April, August, December, so trends are ordered by year and month number.
- The `_week_of_year` columns count weeks from January 1 (`'WW'`), so week 1 is January 1 to 7, and a week never crosses into another year. Paired with the `_year` column, each week is unique. Week 53 is only the last 1 or 2 days of December.
- `victim_age` divides the months as whole numbers, so the decimals are cut off: 23 months becomes 1 year. That's how ages work, a 23-month-old is 1 year old until the second birthday.
- `victim_relationship_to_reporter` shortens the CPSC's labels, like `My Child` to `Child`. Any label not in the CASE keeps its original name.

### complaint_hazards

Every complaint matched against the `hazard_keywords` seed. One row = one complaint and one hazard keyword its description mentions. Read by the 2 hazard gold models.

| Column | Type | Description | Possible values |
|--------|------|-------------|-----------------|
| `incident_report_number` | text | The complaint's public report number. Repeats when a complaint mentions several keywords. | Same as `incident_details_enriched` |
| `product_brand_name` | text | The product's brand. | Same as `incident_details_enriched` |
| `product_category` | text | The product's category. | Same as `incident_details_enriched` |
| `keyword` | text | The hazard word found in the description. `NULL` when none was found. | Keywords from `hazard_keywords`, or `NULL` |
| `hazard` | text | The hazard group of that keyword. `NULL` when no keyword was found. | Hazards from `hazard_keywords`, or `NULL` |

### Notes

- Keywords are matched as whole words, case-insensitive, so `burn` doesn't match "burner" and `fire` doesn't match "fireplace".
- A complaint that mentions `fire` and `flames` gets 2 rows, both with hazard `fire`, so the gold models count with `COUNT(DISTINCT incident_report_number)`.
- Complaints with no hazard words stay, with `keyword` and `hazard` `NULL`, to show how many complaints the keyword list doesn't cover.