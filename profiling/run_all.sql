-- run_all.sql: runs every profiling file in order. Results land in results/profiling/.
-- Run on the UNSCALED sample (factor 1): scaled copies are clones and would
-- make duplicate checks meaningless.
--   docker compose exec db psql -f profiling/run_all.sql

-- How each file saves its result: the query ends with ; which runs it and prints it on screen,
-- then \g (format=csv) <file> runs it once more and writes the same rows to a CSV. The CSV is
-- overwritten on every run, so it always matches the current query and data.

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Print how long each file's query takes.
\timing on
-- Print every result in full instead of pausing page by page at "(END)".
\pset pager off

-- \ir includes a file using a path relative to this file's folder.
\ir 01_row_counts.sql
\ir 02_nulls_and_blanks.sql
\ir 03_orphan_references.sql
\ir 04_coded_values.sql
\ir 05_icd10_codes.sql
\ir 06_copies_that_disagree.sql
\ir 07_date_ranges.sql
\ir 08_date_logic.sql
\ir 09_department_by_month.sql
\ir 10_bills_per_encounter.sql
\ir 11_duplicates.sql
\ir 12_diagnoses_per_encounter.sql
\ir 13_length_of_stay.sql
\ir 14_column_profile.sql
\ir 15_sex_codes.sql
\ir 16_sex_vs_first_name.sql
\ir 17_city_vs_region.sql
\ir 18_text_casing.sql

-- Done.
\echo 'All profiling results saved in results/profiling/'
