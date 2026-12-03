-- indexes_only.sql: the team's simpler alternative, "just add indexes to the clinical
-- database", tested WITHOUT touching it. Copies the clinical tables into a separate schema,
-- gives them the keys and indexes a database administrator would add, and nothing else:
-- no reshaping, no pre-computed answers. The as-is questions are then timed against it.
--   docker compose exec db psql -U healthtech -d healthtech -f alternative/indexes_only.sql

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long each step takes.
\timing on

DROP SCHEMA IF EXISTS clinical_indexed CASCADE;                  -- remove an earlier copy
CREATE SCHEMA clinical_indexed;                                  -- a fresh schema for the copy
SET search_path TO clinical_indexed;                             -- create the copies here

CREATE TABLE specialties AS TABLE clinical.specialties;          -- exact copies of the 8 tables,
CREATE TABLE departments AS TABLE clinical.departments;          -- same rows, same problems
CREATE TABLE providers   AS TABLE clinical.providers;
CREATE TABLE patients    AS TABLE clinical.patients;
CREATE TABLE encounters  AS TABLE clinical.encounters;
CREATE TABLE diagnoses   AS TABLE clinical.diagnoses;
CREATE TABLE procedures  AS TABLE clinical.procedures;
CREATE TABLE billing     AS TABLE clinical.billing;

ALTER TABLE specialties ADD PRIMARY KEY (specialty_id);          -- the primary keys the clinical
ALTER TABLE departments ADD PRIMARY KEY (department_id);         -- schema already has (copies
ALTER TABLE providers   ADD PRIMARY KEY (provider_id);           -- made with CREATE TABLE AS
ALTER TABLE patients    ADD PRIMARY KEY (patient_id);            -- do not keep them)
ALTER TABLE encounters  ADD PRIMARY KEY (encounter_id);
ALTER TABLE diagnoses   ADD PRIMARY KEY (diagnosis_id);
ALTER TABLE procedures  ADD PRIMARY KEY (procedure_id);
ALTER TABLE billing     ADD PRIMARY KEY (billing_id);

CREATE INDEX ON encounters (patient_id, admission_date);         -- a patient's visits in date order (Q3)
CREATE INDEX ON encounters (specialty_id, admission_date);       -- visits by specialty and date (Q1)
CREATE INDEX ON encounters (provider_id);                        -- visits by provider
CREATE INDEX ON diagnoses (encounter_id);                        -- a visit's diagnoses (Q2)
CREATE INDEX ON procedures (encounter_id);                       -- a visit's procedures (Q2)
CREATE INDEX ON billing (encounter_id);                          -- a visit's bills (Q4)
CREATE INDEX ON billing (billed_at);                             -- bills by date (Q4)

ANALYZE;                                                         -- fresh statistics for the planner
\echo 'clinical_indexed created: the clinical tables plus indexes, nothing else.'
