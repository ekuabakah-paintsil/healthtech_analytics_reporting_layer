-- 09_refresh_log.sql: one row per successful refresh: when it ran, how long it took, and
-- whether the reporting layer's totals matched the clinical schema's (reconciliation).
-- The test is exact: any difference fails the refresh. The deltas (reporting minus clinical)
-- are stored as well, and a failing refresh prints them in its error message (load/10), so the
-- size of a mismatch is visible, not only the fact that there was one.
-- Written by load/10_refresh_log.sql; read by improvement/check_refresh.sql.

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Create the table in the reporting schema.
SET search_path TO reporting;  -- tables are created in the reporting schema

CREATE TABLE refresh_log (                                    -- one row per refresh that was published
  refresh_id        integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,  -- 1, 2, 3
  started_at        timestamptz NOT NULL,                     -- when the refresh began
  finished_at       timestamptz NOT NULL,                     -- when it finished
  seconds           numeric(10,1) NOT NULL,                   -- how long it took
  clinical_visits   integer NOT NULL,                         -- visits in the clinical schema
  reporting_visits  integer NOT NULL,                         -- visits in fact_encounter
  clinical_bills    integer NOT NULL,                         -- bills in the clinical schema
  reporting_bills   integer NOT NULL,                         -- bills in fact_billing
  clinical_charged  numeric(16,2) NOT NULL,                   -- total charged, clinical schema
  reporting_charged numeric(16,2) NOT NULL,                   -- total charged, summary table (Q4's source)
  bills_no_visit    integer NOT NULL,                         -- bills kept with no matching visit
  possible_duplicates integer NOT NULL,                       -- bills flagged as possible repeats
  visits_delta      integer GENERATED ALWAYS AS (reporting_visits - clinical_visits) STORED,  -- 0 when matched
  bills_delta       integer GENERATED ALWAYS AS (reporting_bills - clinical_bills) STORED,    -- 0 when matched
  charged_delta     numeric(16,2) GENERATED ALWAYS AS (reporting_charged - clinical_charged) STORED,  -- 0.00 when matched
  checks_passed     boolean NOT NULL);                        -- every delta is zero
