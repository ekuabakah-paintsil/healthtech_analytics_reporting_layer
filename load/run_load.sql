-- run_load.sql: refreshes the whole reporting layer from the clinical schema.
--   docker compose exec db psql -U healthtech -d healthtech -f load/run_load.sql
-- One transaction: readers see the old data until COMMIT, never half a refresh, and an
-- error anywhere undoes everything. Safe to run twice. A second refresh started while
-- one is running finds the lock taken and stops, rather than loading twice (topic 11.2).
-- Repeatable Read: every step reads the clinical schema as it was at one instant, so the
-- final check compares tables loaded from the same moment. The refresh only reads clinical
-- and is the only writer to reporting, so it has nothing to conflict with and needs no retry.

-- Stop at the first error; the transaction is then rolled back.
\set ON_ERROR_STOP on
-- Show how long each step takes.
\timing on

BEGIN ISOLATION LEVEL REPEATABLE READ;                           -- one transaction, one snapshot
-- Try to take lock 4004 for this transaction; got_lock becomes true or false.
SELECT pg_try_advisory_xact_lock(4004) AS got_lock \gset
-- Got it: carry on. Not got it: another refresh holds it, so undo and stop.
\if :got_lock
  \echo 'Lock taken: refreshing the reporting layer.'
\else
  \echo 'Another refresh is running: stopping without changes.'
  ROLLBACK;  -- nothing was changed; end the transaction
  \quit
\endif

-- The load steps, in order (\ir runs a file from this folder).
\ir 01_small_dimensions.sql
\ir 02_dim_patient.sql
\ir 03_dim_provider.sql
\ir 04_code_dimensions.sql
\ir 05_encounter_flags.sql
\ir 06_fact_encounter.sql
\ir 07_bridges.sql
\ir 08_fact_billing.sql
\ir 09_summary_tables.sql
\ir 10_refresh_log.sql

COMMIT;                                                          -- publish the new data, release the lock
ANALYZE reporting.fact_encounter, reporting.fact_billing;        -- refresh the planner's statistics
\echo 'Reporting layer refreshed.'
