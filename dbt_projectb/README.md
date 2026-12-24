# dbt_projectb

dbt (data build tool) transformation layer for projectB. Runs SQL transformations against the Supabase PostgreSQL database, generating snapshot, silver and gold layer tables from the raw SaferProducts data loaded by the ETL.

## Project structure

```
dbt_projectb/
├── dbt_project.yml       # project config: name, profile, folder-to-schema mappings, test severity
├── packages.yml          # dbt package dependencies (dbt_utils)
├── package-lock.yml      # exact package versions installed by dbt deps
├── analyses/
│   └── common_words.sql
├── seeds/
│   └── hazard_keywords.csv
├── snapshots/
│   ├── company_details_snapshot.sql
│   ├── incident_details_snapshot.sql
│   ├── locales_snapshot.sql
│   ├── product_categories_snapshot.sql
│   ├── relationship_types_snapshot.sql
│   ├── severity_types_snapshot.sql
│   ├── sexes_snapshot.sql
│   └── source_types_snapshot.sql
├── models/
│   ├── schema.yml        # source definitions and data quality tests
│   ├── silver/
│   │   ├── complaint_hazards.sql
│   │   └── incident_details_enriched.sql
│   └── gold/
│       ├── brand_complaint_rank.sql
│       ├── brand_latest_complaint.sql
│       ├── complaints_by_incident_location.sql
│       ├── complaints_by_manufacturer_state.sql
│       ├── complaints_by_month.sql
│       ├── complaints_by_product_category.sql
│       ├── complaints_by_source.sql
│       ├── complaints_by_victim_gender.sql
│       ├── complaints_by_victim_relationship.sql
│       ├── complaints_by_week.sql
│       ├── complaints_by_year.sql
│       ├── days_incident_to_report.sql
│       ├── days_to_publication.sql
│       ├── deleted_complaints.sql
│       ├── edited_complaints.sql
│       ├── hazard_keywords_by_brand.sql
│       ├── hazard_keywords_by_category.sql
│       ├── manufacturer_count.sql
│       ├── manufacturer_reply_rate.sql
│       ├── product_age_at_incident.sql
│       ├── product_condition_by_category.sql
│       ├── retailer_complaint_rank.sql
│       ├── severity_by_product_category.sql
│       └── victim_age_group_by_category.sql
└── macros/
    └── generate_schema_name.sql
```

## Configuration

`dbt_project.yml` holds the project name, the database profile to use, folder paths and the mapping between folders and Supabase schemas:

- `snapshots/` → `saferproducts_snapshots` schema in Supabase, set with `+target_schema` since this project runs dbt 1.8
- `seeds/` → `saferproducts_seeds` schema in Supabase
- `models/silver/` → `saferproducts_silver` schema in Supabase
- `models/gold/` → `saferproducts_gold` schema in Supabase

It also sets `+severity: warn` on every data test, so a failed test is reported as a warning instead of failing the run. The data is the CPSC's, not mine, so if their data changes, I want to know about it without breaking the pipeline.

`profiles.yml` lives at `~/.dbt/profiles.yml` and holds the Supabase database credentials. The GitHub Actions workflow generates its own `profiles.yml` with `sslmode: require`, so dbt's connection to Supabase is always encrypted with SSL.

## Macros

### generate_schema_name
Overrides dbt's built-in `generate_schema_name` macro. By default dbt concatenates the target schema (`public`) with custom schemas, giving names like `public_saferproducts_silver`. This macro returns the custom schema name directly, like `saferproducts_silver`, without any prefix.

## Analyses

| Analysis | Description |
|----------|-------------|
| `common_words` | Counts the most common words across all complaint descriptions. Never builds a table, it's a one-time query run by hand to pick the hazard words for the `hazard_keywords` seed. |

## Seeds

| Seed | Description |
|------|-------------|
| `hazard_keywords` | 115 hazard words picked with `common_words`, each mapped to one of 20 hazards, like `flames` and `smoke` to `fire`. Read by `complaint_hazards`. |

## Snapshots

Raw is truncated and reloaded on every ETL run, so it only holds the latest copy of the CPSC's data. One snapshot per raw table keeps the history of every change (SCD Type 2), so complaints the CPSC edits or deletes are never lost.

All 8 use `strategy='check'` with `check_cols='all'`, creating a new version whenever any column changes, and `invalidate_hard_deletes=True`, closing a row's current version when it disappears from raw. `dbt_utils.star()` selects every column except `id` and `upload_timestamp`, since those change on every load and would create a fake new version every day.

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

## Models

### Silver layer

| Model | Description |
|-------|-------------|
| `incident_details_enriched` | Builds the current complaints from the snapshots, keeping only current versions (`dbt_valid_to IS NULL`). LEFT JOINs the 7 lookup snapshots to turn IDs into readable names, converts the OData dates and breaks them down into day of week, week of year, month, month number and year, casts the yes/no columns to boolean and converts the victim's age from months to years. |
| `complaint_hazards` | Matches every complaint description against the `hazard_keywords` seed as whole words, case-insensitive, with the `~*` regex operator. One row per complaint and hazard keyword it mentions. Complaints with no hazard words stay with a `NULL` hazard. |

### Gold layer

| Model | Question it answers |
|-------|---------------------|
| `brand_complaint_rank` | Which brands have the most complaints? Uses the `RANK()` window function. |
| `brand_latest_complaint` | What is the most recent complaint for each brand? Uses the `ROW_NUMBER()` window function. |
| `retailer_complaint_rank` | Which retailers sold the products with the most complaints? Uses the `RANK()` window function. |
| `manufacturer_count` | How many different manufacturers show up in the complaints? Counted by name as typed, so spelling variants of one company count separately. |
| `manufacturer_reply_rate` | How many complaints did each manufacturer receive, how many did they reply to, and what percentage is that? |
| `complaints_by_manufacturer_state` | How many complaints are there per manufacturer state? |
| `complaints_by_product_category` | How many complaints are there per product category? |
| `severity_by_product_category` | How serious are the incidents in each product category? |
| `product_condition_by_category` | In each product category, how many products were damaged or modified before the incident? |
| `product_age_at_incident` | On average, how old were the products in each category when the incident happened, and how long had the owners had them? |
| `victim_age_group_by_category` | How many complaints fall into each victim age group (0-4, 5-12, 13-17, 18-64, 65+) in each product category? |
| `complaints_by_victim_gender` | How many complaints are there per victim gender? |
| `complaints_by_victim_relationship` | Who were the victims to the people reporting, and how many complaints each? |
| `complaints_by_week` | How many complaints were filed per week and year? |
| `complaints_by_month` | How many complaints were filed per month and year? |
| `complaints_by_year` | How many complaints were filed per year? |
| `complaints_by_source` | How did the complaints reach the CPSC? |
| `complaints_by_incident_location` | Where did the incidents happen? |
| `days_incident_to_report` | On average, how many days pass between an incident and its report? |
| `days_to_publication` | On average, how many days pass between a report and its publication? |
| `deleted_complaints` | Which complaints did the CPSC delete? Built from `incident_details_snapshot`, with `HAVING`. |
| `edited_complaints` | Which complaints did the CPSC edit? Built from `incident_details_snapshot`, with `HAVING`. |
| `hazard_keywords_by_brand` | How many complaints does each brand have per hazard? |
| `hazard_keywords_by_category` | How many complaints does each product category have per hazard? |

## Data quality tests

Data quality tests are defined in schema.yml and run with dbt test. Tests include not_null, unique, accepted_values and dbt_utils.expression_is_true across `incident_details_enriched` columns, like the publication date never coming before the report date, and the victim's age never being negative. Tests are applied at the silver layer only, enforcing data quality upstream ensures gold layer models inherit clean data. Testing downstream in gold would catch issues too late. Every test is set to warn, so a failed test never stops the pipeline.

## Commands

```bash
dbt deps          # install packages listed in packages.yml
dbt seed          # load the CSVs in seeds/ into the database
dbt snapshot      # record changes in the raw tables into the snapshots
dbt run           # build all models in dependency order
dbt test          # run all data quality tests
dbt clean         # clear compiled SQL and run artifacts from target/
```