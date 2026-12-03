-- run_ddl.sql: creates the whole reporting schema, in order.
--   docker compose exec db psql -U healthtech -d healthtech -f ddl/run_ddl.sql
-- Running it again starts the reporting schema from scratch (the clinical schema is untouched).

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on

-- \ir includes a file using a path relative to this file's folder.
\ir 01_schema.sql
\ir 02_small_dimensions.sql
\ir 03_people_dimensions.sql
\ir 04_code_dimensions.sql
\ir 05_fact_encounter.sql
\ir 06_fact_billing_and_bridges.sql
\ir 07_summary_tables.sql
\ir 08_indexes.sql
\ir 09_refresh_log.sql

-- Done.
\echo 'Reporting schema created.'
