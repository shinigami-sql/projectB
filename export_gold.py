# reads each gold table into a DataFrame with read_sql(), so it can be turned into rows for gold_dashboard.json
import pandas as pd

# holds the project's message strings and lists, used here for the gold_tables list and the SQLAlchemy error message
import constants

# built into Python, no pip install needed — writes the dictionary of gold tables into gold_dashboard.json with json.dump()
import json

# logging module, used here to log which gold table failed to export and why
# this script runs on its own, without logfile_generator, so logging.error() writes to the terminal,
# which on GitHub Actions is the workflow's log
import logging

# built into Python, no pip install needed — used here to read DATABASE_URL from the environment
# and to create the dashboard_data folder where gold_dashboard.json gets saved
import os

# imports load_dotenv function, reads the .env file in the project folder and
# loads DATABASE_URL into the session environment
from dotenv import load_dotenv

# sits on top of psycopg2 and manages the connections,
# used here to create the engine and open the connection the gold tables are read through
import sqlalchemy

# parent of every SQLAlchemy error, so one except catches any failure while reading the gold tables
from sqlalchemy.exc import SQLAlchemyError

# load_dotenv reads the .env file and injects its key-value pairs into the environment,
# override=False keeps the variables already in the environment, so the GitHub Actions secrets aren't overwritten
load_dotenv(override=False)

# os.environ is the environment variables pool, .get('DATABASE_URL') pulls the db url from it by key name
db_url = os.environ.get('DATABASE_URL')

# creates the dashboard_data folder if it doesn't exist, 'exist_ok=True' prevents an error if the folder already exists,
# reason why I need it: open() won't create a folder, and on GitHub Actions the folder isn't there
os.makedirs('dashboard_data', exist_ok=True)

# create_engine() builds the engine from DATABASE_URL, it doesn't connect yet,
# a connection only opens when engine.connect() is called inside export
engine = sqlalchemy.create_engine(db_url)


# reads every gold table and saves them all into one JSON file the dashboard page loads
def export():
	try:
		# table starts empty so it exists even if the connection fails before the loop,
		# reason why: the except uses table, and without this it would crash with a NameError
		table = ''

		# counts the gold tables read, starts at 0 and goes up by 1 per table,
		# reason why: the final message shows how many tables made it into the file
		count = 0

		# engine.connect() opens the connection and closes it when the block ends,
		# connect() and not begin() because this only reads, there's nothing to commit
		with engine.connect() as connection:
			# one key per gold table, its value is that table's list of rows
			gold_dictionary = {}

			# read_sql() runs the SELECT on the connection and returns the table as a DataFrame,
			# to_dict('records') turns it into a list of dictionaries, one per row with all its columns,
			# then the rows go into gold_dictionary under the table's name and count goes up by 1
			for table in constants.gold_tables:

				gold_query = pd.read_sql(sqlalchemy.text(f'SELECT * FROM saferproducts_gold.{table}'), connection)

				# pandas fills empty values with NaN, which isn't valid JSON and breaks the page,
				# astype(object) lets every column hold None, and where() keeps each value that isn't empty and puts None in the rest,
				# json.dump then writes None as null, which browsers accept
				
				gold_query = gold_query.astype(object).where(gold_query.notna(), None)
				gold_rows = gold_query.to_dict('records')
				gold_dictionary[table] = gold_rows
				count += 1

			# written once after the loop, so the file holds all 24 tables
			# 'w' replaces yesterday's file instead of adding to it,
			# default=str turns dates and decimals into text, reason why: json.dump can't save them and would raise a TypeError
			with open('dashboard_data/gold_dashboard.json', 'w') as json_file:
				json.dump(gold_dictionary, json_file, default=str)  # indent=4 puts each key and row on its own line, 4 spaces per level

		# only reached when every table was read and the file was written, count says how many tables it holds
		print(f'Gold export finished: {count} tables saved to gold_dashboard.json')

	# SQLAlchemyError is the parent of every SQLAlchemy error, so this catches any of them,
	# the table name goes in the log so we know exactly which table failed to export
	except SQLAlchemyError as e:
		print(constants.sql_alchemy_error)
		logging.error(f'{table}: export failed, SQLAlchemyError: {e}')


# runs export() only when this file is run directly, not when another file imports it
if __name__ == '__main__':
	export()