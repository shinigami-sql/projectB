# projectB

This is an educational project to practice Python and its libraries, exploring data engineering concepts by building a real pipeline from scratch on public data.

The data comes from [SaferProducts.gov](https://www.saferproducts.gov), the Consumer Product Safety Commission's (CPSC) public database of consumer complaints about potentially dangerous products. It publishes thousands of public reports about products that injured people or put them at risk, but very little analysis is done on them. This project turns that raw data into insights about which brands and products draw the most complaints, which hazards show up the most, and how manufacturers respond.

**Live dashboard:** [shinigami-sql.github.io/projectB](https://shinigami-sql.github.io/projectB), updated every day.

> **Disclaimer:** this is a personal portfolio project built for learning. It is not affiliated with or endorsed by the CPSC, and only uses the public data the CPSC publishes on SaferProducts.gov. Complaints are submitted by the public and not verified, so every number here means "what was reported", not "what was proven". See [`docs/ABOUT_THE_DATA.md`](docs/ABOUT_THE_DATA.md) for details.

The pipeline pulls 8 tables from the SaferProducts API (OData v2) page by page — `IncidentDetails`, `CompanyDetails`, `SourceTypes`, `SeverityTypes`, `Locales`, `RelationshipTypes`, `Sexes` and `ProductCategories`. Each table is cleaned in Python, dropping unused columns, converting decimal ID columns back to whole numbers and renaming columns and tables to snake_case, then loaded into the `saferproducts_raw` schema on Supabase. Each load truncates the table and inserts the new data in a single transaction, so a failed table never stays half loaded. Every step is logged to a timestamped activity log.

From there, dbt takes over: snapshots keep the history of every raw table (SCD Type 2), since raw is fully replaced on every load, so complaints the CPSC edits or deletes are never lost. Silver cleans the complaints and matches each description against a hand-built list of hazard words, and gold turns that into the final insights.

Last, `export_gold.py` reads all 24 gold tables and saves them into one file, `dashboard_data/gold_dashboard.json`, which the dashboard page loads. The page never connects to the database, so the Supabase credentials stay in GitHub Actions.

## How to run

Create a `.env` file in the project root with `CHROME_USER_AGENT`, `SAFERPRODUCTS_BASE_API_URL`, `SAFERPRODUCTS_API_KEY` and `DATABASE_URL` variables pointing to your API access and database — this makes the project plug and play, swap the values for local or production without changing any code. SaferProducts blocks the default `python-requests` User-Agent, so `CHROME_USER_AGENT` must hold Chrome's User-Agent string.

**Database setup** — creates the raw schema, since PostgreSQL won't create it when the tables are created, then run the SQL scripts in `table_schema_scripts/raw` to create the 8 raw tables:

```sql
CREATE SCHEMA IF NOT EXISTS saferproducts_raw;
```

**Pipeline** — pulls every table from the API, cleans it and loads it into the database:

```bash
python3 main.py  # macOS/Linux
python main.py   # Windows
```

**dbt** — needs a `projectb` profile in `~/.dbt/profiles.yml` pointing to the same database. Then, from inside `dbt_projectb/`:

```bash
dbt deps      # installs dbt_utils
dbt seed      # loads hazard_keywords into saferproducts_seeds
dbt snapshot  # records the history of every raw table into saferproducts_snapshots
dbt run       # builds silver, then gold
dbt test      # runs the data quality tests
```

**Export** — reads every gold table and saves them into `dashboard_data/gold_dashboard.json`:

```bash
python3 export_gold.py  # macOS/Linux
python export_gold.py   # Windows
```

**Dashboard** — browsers won't let the page load the JSON straight from your computer, so serve the folder first, then open `localhost:8000`:

```bash
cd dashboard_data
python3 -m http.server
```

## Dashboard

`dashboard_data/index.html` is a single page that loads `gold_dashboard.json` and builds every box from it. It shows the key numbers, reports per week, month or year, the top 10 brands, retailers, hazards and manufacturers, the victims, a map of manufacturer states, and every report the CPSC edited or removed. It's made for computer screens: on screens narrower than 900px it shows a notice instead.

`gold_dashboard.json` is in `.gitignore`, since the workflow creates a fresh one on every run.

## Documentation

- [`docs/ABOUT_THE_DATA.md`](docs/ABOUT_THE_DATA.md) — how a complaint goes from being filed to being public, and what that means for anyone reading the data
- [`docs/DATA_DICTIONARY.md`](docs/DATA_DICTIONARY.md) — every raw, snapshot, seed and silver table and its columns
- [`dbt_projectb/README.md`](dbt_projectb/README.md) — the dbt project's structure, configuration, snapshots, seed and every model, with the question each gold model answers
- [`table_schema_scripts/raw`](table_schema_scripts/raw) — the SQL scripts that create the 8 raw tables
- [`dashboard_data/index.html`](dashboard_data/index.html) — the dashboard page

## dbt layers

| Layer | Schema | What's in it |
|-------|--------|--------------|
| Snapshots | `saferproducts_snapshots` | 8 snapshots, one per raw table, strategy `check` with `invalidate_hard_deletes` |
| Seeds | `saferproducts_seeds` | `hazard_keywords`, 115 hazard words in 20 hazards, picked with `analyses/common_words.sql` |
| Silver | `saferproducts_silver` | `incident_details_enriched`, the current complaints with readable names and converted dates, and `complaint_hazards`, each complaint matched against the hazard words |
| Gold | `saferproducts_gold` | 24 models: brand and retailer rankings, latest complaint per brand, manufacturer count and reply rates, complaints by state, category, week, month, year, source, location, victim age, gender and relationship, severity and product condition by category, product age, days to report and to publish, deleted and edited complaints, and hazards by brand and category |

Tests run with `severity: warn`: the data is the CPSC's, not mine, so a change on their side shows up as a warning instead of breaking the pipeline.

## Libraries

- pandas
- requests
- SQLAlchemy
- psycopg2
- python-dotenv
- dbt-core
- dbt-postgres
- json (built-in)
- logging (built-in)
- os (built-in)
- re (built-in)
- time (built-in)

## Tools

- PostgreSQL
- Supabase
- dbt
- GitHub Actions
- GitHub Pages

## GitHub Actions

Workflow files are located in `.github/workflows/`. All three run once a day: the CPSC publishes new complaints every business day, and a daily snapshot means only a complaint published and deleted within the same day can slip past `deleted_complaints`, without pulling the whole API more often than needed.

- **ProjectB SaferProducts ETL** — runs every day at 2PM UTC (9AM EST). Runs `main.py`, pulling every table from the API and loading it into Supabase
- **dbt workflow** — runs every day at 4PM UTC (11AM EST), 2 hours after the ETL. Runs `dbt deps`, `dbt seed`, `dbt snapshot`, `dbt run` and `dbt test`
- **ProjectB Dashboard Load** — runs every day at 5PM UTC (12PM EST), 1 hour after dbt. Runs `export_gold.py`, then deploys `dashboard_data/` to GitHub Pages, so the dashboard updates with the new data

All three can also be triggered manually from the Actions tab. When triggering by hand, run them in order: the ETL, then dbt, then the dashboard load.

GitHub Pages is set to deploy from GitHub Actions in Settings → Pages → Source. Each run deploys a fresh copy of the page and its JSON, replacing the one before.

### Required secrets

The workflows require the following repository secrets set in GitHub Settings → Secrets and variables → Actions. The Supabase session pooler connection string must be used instead of the direct connection — GitHub Actions only supports IPv4 and the direct connection is IPv6 only on the free tier.

For security, this project forces every connection to Supabase to be encrypted with SSL, the `DATABASE_URL` secret ends with `?sslmode=require`, and the dbt profile sets `sslmode: require`. Supabase doesn't require it, but with it the connection fails instead of falling back to unencrypted. Locally the project runs against a PostgreSQL database on `localhost`, so the local `.env` doesn't use `sslmode=require`, since the data never leaves the computer and there's nothing to encrypt.

| Secret | Used in | Description |
|--------|---------|-------------|
| `CHROME_USER_AGENT` | ETL workflow | Chrome's User-Agent string |
| `SAFERPRODUCTS_BASE_API_URL` | ETL workflow | SaferProducts API base URL |
| `SAFERPRODUCTS_API_KEY` | ETL workflow | SaferProducts API key |
| `DATABASE_URL` | ETL workflow and dashboard load workflow | Full Supabase session pooler connection string, used by `main.py` and `export_gold.py` |
| `DB_HOST` | dbt workflow | Supabase session pooler host, used in the dbt profile |
| `DB_USER` | dbt workflow | Supabase database user, used in the dbt profile |
| `DB_PASSWORD` | dbt workflow | Supabase database password, used in the dbt profile |

### dbt version note

dbt-core 1.8.7 and dbt-postgres 1.8.2, both locally and on GitHub Actions. The adapter's version must match dbt-core's first two numbers, 1.8. On 1.8, snapshots use `+target_schema` and `invalidate_hard_deletes=True`. Newer versions replace them with `+schema` and `hard_deletes`.

## What's new?

- Added `export_gold.py`, which reads all 24 gold tables into `dashboard_data/gold_dashboard.json`, turning empty values into `null` and dates and decimals into text so the file is valid JSON
- Added the dashboard, `dashboard_data/index.html`, a single page built from the gold tables
- Added the ProjectB Dashboard Load workflow, which runs the export and deploys the dashboard to GitHub Pages every day
- Built the dbt layer: 8 snapshots (SCD Type 2), 2 silver models and 24 gold models, with data quality tests
- Added the `hazard_keywords` seed, picked from the most common words in the complaint descriptions with `analyses/common_words.sql`, and `complaint_hazards`, which matches every description against it as whole words
- Added `deleted_complaints` and `edited_complaints`, built from the snapshots, to catch complaints the CPSC changes or removes, since deleted complaints leave no public trace
- Added `manufacturer_count`, the number of different manufacturers named in the complaints
- Added week of year columns to `incident_details_enriched`, and `complaints_by_week` and `complaints_by_year`, so complaints can be viewed by week, month or year
- Added the daily ETL and dbt workflows with GitHub Actions
- Filled in `DATA_DICTIONARY.md` and added the dbt project's own README
- Added a disclaimer: the project isn't affiliated with or endorsed by the CPSC

## What's next?

projectB is complete. The extract, transform and load steps run daily, dbt builds the snapshots, silver and gold models after every load, and the dashboard updates itself with the new data.