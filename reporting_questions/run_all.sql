-- run_all.sql: answers the four questions from the reporting layer (build it first:
-- ddl/run_ddl.sql, then load/run_load.sql). Results land in results/reporting_questions/.
-- Works the same on Windows, macOS and Linux, because psql runs inside the container:
--   docker compose exec db psql -f reporting_questions/run_all.sql

-- How each file saves its result: the query ends with ; which runs it and prints it on screen,
-- then \g (format=csv) <file> runs it once more and writes the same rows to a CSV. The CSV is
-- overwritten on every run, so it always matches the current query and data.

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Print every result in full instead of pausing page by page at "(END)".
\pset pager off

-- \ir includes a file using a path relative to this file's folder.
\ir r1_specialty_volume_by_month.sql
\ir r2_diagnosis_procedure_pairs.sql
\ir r3_readmission_rate_by_specialty.sql
\ir r3b_readmission_rate_standard.sql
\ir r4_revenue_by_specialty_by_month.sql

-- Done.
\echo 'All answers saved in results/reporting_questions/'
