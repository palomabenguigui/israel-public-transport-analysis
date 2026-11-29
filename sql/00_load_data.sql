-- 00_load_data.sql
-- Loads the Israel GTFS static feed (Ministry of Transport) into DuckDB.
-- Source: https://gtfs.mot.gov.il/gtfsfiles/israel-public-transportation.zip
-- Run from the project root: duckdb transit.duckdb < sql/00_load_data.sql

CREATE OR REPLACE TABLE agency   AS SELECT * FROM read_csv('data/raw/gtfs/agency.txt');
CREATE OR REPLACE TABLE routes   AS SELECT * FROM read_csv('data/raw/gtfs/routes.txt');
CREATE OR REPLACE TABLE trips    AS SELECT * FROM read_csv('data/raw/gtfs/trips.txt');
-- stops.txt contains malformed records in the source file (e.g. stop 35135 has
-- its name repeated across several lines with unquoted line breaks).
-- Malformed rows are skipped and logged in reject_errors for auditing.
CREATE OR REPLACE TABLE stops AS
SELECT * FROM read_csv('data/raw/gtfs/stops.txt', ignore_errors = true, store_rejects = true);

-- Show which rows were rejected (reject tables only live during this session)
SELECT line, error_type, csv_line FROM reject_errors;
CREATE OR REPLACE TABLE calendar AS SELECT * FROM read_csv('data/raw/gtfs/calendar.txt');

-- GTFS times can exceed 24:00:00 (e.g. 25:30:00 = 1:30 AM the next day),
-- so they are loaded as text instead of TIME.
CREATE OR REPLACE TABLE stop_times AS
SELECT * FROM read_csv(
    'data/raw/gtfs/stop_times.txt',
    types = {'arrival_time': 'VARCHAR', 'departure_time': 'VARCHAR'}
);