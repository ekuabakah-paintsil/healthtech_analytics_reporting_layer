-- 07_summary_tables.sql: pre-computed answers, rebuilt from the facts on every refresh,
-- so the questions read a few hundred rows instead of scanning every visit.
-- Distinct patients are stored per month and cannot be added across months.

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Create the tables in the reporting schema.
SET search_path TO reporting;  -- tables are created in the reporting schema

CREATE TABLE agg_specialty_month (                       -- Q1: volume per month, specialty and visit type
  month_start       date    NOT NULL,                    -- first day of the admission month
  specialty_key     integer NOT NULL REFERENCES dim_specialty,  -- which specialty
  visit_type        text    NOT NULL,                    -- outpatient / inpatient / emergency
  encounters        integer NOT NULL,                    -- visits
  distinct_patients integer NOT NULL,                    -- different patients that month
  PRIMARY KEY (month_start, specialty_key, visit_type));  -- one row per combination

CREATE TABLE agg_revenue_month (                         -- Q4: revenue per billing month and specialty
  month_start   date          NOT NULL,                  -- first day of the billing month
  specialty_key integer       NOT NULL REFERENCES dim_specialty,  -- 0 = bill with no visit
  bills         integer       NOT NULL,                  -- bills
  charged       numeric(14,2) NOT NULL,                  -- amount billed
  paid          numeric(14,2) NOT NULL,                  -- amount received
  PRIMARY KEY (month_start, specialty_key));             -- one row per combination

CREATE TABLE agg_dx_px_pair (                            -- Q2: visits per diagnosis + procedure pair
  diagnosis_key        integer NOT NULL REFERENCES dim_diagnosis,   -- the condition
  procedure_key        integer NOT NULL REFERENCES dim_procedure,   -- the procedure
  encounters_with_both integer NOT NULL,                 -- visits where both were recorded
  PRIMARY KEY (diagnosis_key, procedure_key));           -- one row per pair
