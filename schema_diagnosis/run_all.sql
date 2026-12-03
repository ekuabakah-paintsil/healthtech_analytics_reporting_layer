-- run_all.sql: runs every schema-diagnosis file in order.
-- Results land in schema_diagnosis_results/
--   docker compose exec db psql -U healthtech -d healthtech -f schema_diagnosis/run_all.sql

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Print how long each file's query takes.
\timing on
-- Print every result in full instead of pausing page by page at "(END)".
\pset pager off

-- \ir includes a file using a path relative to this file's folder.
\ir 01_column_catalog.sql
\ir 02_constraint_summary.sql
\ir 03_join_columns_without_index.sql
\ir 04_relationship_cardinality.sql
\ir 05_dependency_checks.sql
\ir 06_payment_status_vs_amounts.sql

-- Done.
\echo 'All schema diagnosis results saved in schema_diagnosis_results/'
