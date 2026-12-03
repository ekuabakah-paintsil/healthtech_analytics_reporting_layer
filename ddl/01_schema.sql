-- 01_schema.sql: creates the empty reporting schema, beside the clinical one.
-- The clinical schema is never changed: everything the reporting layer needs lives here.
-- Running this again drops the reporting schema and everything in it, then starts clean.

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on

DROP SCHEMA IF EXISTS reporting CASCADE;   -- remove any earlier version, with all its tables
CREATE SCHEMA reporting;                   -- a fresh, empty schema for the reporting layer
COMMENT ON SCHEMA reporting IS             -- describe it for anyone browsing the database
  'Reporting layer for HealthTech: star schema built from the clinical schema, which it never modifies.';  -- the description text
