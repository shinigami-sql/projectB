# messages

request_exception_error = 'Download failed — check the log file for details'
bad_zip_file_error = 'Unzip failed, the downloaded file is not a valid zip'
sql_alchemy_error = 'Load to Supabase failed — check the log file for details'

# variables
raw_schema = 'saferproduts_raw'


# lists

# the SaferProducts API tables pulled every run — each name is the table's href, added to the base URL in 'response'
saferproducts_tables = [
    'IncidentDetails',
    'CompanyDetails',
    'SourceTypes',
    'SeverityTypes',
    'Locales',
    'RelationshipTypes',
    'Sexes',
    'ProductCategories'
]

# columns dropped from every table's DataFrame before loading: __metadata is the CPSC's internal address,
# and the rest are just links to related tables, we already have their IDs to join on later
columns_to_drop = [
    '__metadata',
    'Location',
    'IncidentDetails',
    'SourceType',
    'SeverityType',
    'Locale',
    'RelationshipType',
    'Sex',
    'ProductCategory',
    'CompanyComments',
    'IncidentDocuments',
    'RecallProductManufacturers',
    'RecallProductCategories'
]

# every gold model dbt builds in saferproducts_gold, the export reads each one and saves it into data.json under its own name
gold_tables = [
    'brand_complaint_rank',
    'brand_latest_complaint',
    'complaints_by_incident_location',
    'complaints_by_manufacturer_state',
    'complaints_by_month',
    'complaints_by_product_category',
    'complaints_by_source',
    'complaints_by_victim_gender',
    'complaints_by_victim_relationship',
    'complaints_by_week',
    'complaints_by_year',
    'days_incident_to_report',
    'days_to_publication',
    'deleted_complaints',
    'edited_complaints',
    'hazard_keywords_by_brand',
    'hazard_keywords_by_category',
    'manufacturer_count',
    'manufacturer_reply_rate',
    'product_age_at_incident',
    'product_condition_by_category',
    'retailer_complaint_rank',
    'severity_by_product_category',
    'victim_age_group_by_category'
]
