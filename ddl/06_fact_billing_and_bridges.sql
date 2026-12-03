-- 06_fact_billing_and_bridges.sql: bills (grain: one row per bill) and the two bridges
-- that link each visit to its diagnoses and procedures without double counting.

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Create the tables in the reporting schema.
SET search_path TO reporting;  -- tables are created in the reporting schema

CREATE TABLE fact_billing (                                            -- one row per bill
  billing_id         integer PRIMARY KEY,                              -- bill ID from the clinical schema
  encounter_id       integer,                                          -- its visit; NOT a foreign key, so
                                                                       -- bills with no visit can be kept
  specialty_key      integer NOT NULL REFERENCES dim_specialty,        -- the visit's specialty, 0 if no visit
  billed_date_key    date    NOT NULL REFERENCES dim_date,             -- day billed
  payer_type         text,                                             -- as recorded
  payment_status     text,                                             -- as recorded (unreliable: F-12)
  charge_amount      numeric(12,2),                                    -- amount billed
  paid_amount        numeric(12,2),                                    -- amount received
  has_encounter      boolean NOT NULL,                                 -- false = visit does not exist
  possible_duplicate boolean NOT NULL);                                -- same visit, amount and date as an earlier bill

CREATE TABLE bridge_encounter_diagnosis (                              -- one row per visit and condition
  encounter_id  integer NOT NULL REFERENCES fact_encounter,            -- the visit
  diagnosis_key integer NOT NULL REFERENCES dim_diagnosis,             -- the condition (tidied code)
  is_primary    boolean NOT NULL,                                      -- main reason for the visit
  PRIMARY KEY (encounter_id, diagnosis_key));                          -- each condition once per visit

CREATE TABLE bridge_encounter_procedure (                              -- one row per visit and procedure
  encounter_id  integer NOT NULL REFERENCES fact_encounter,            -- the visit
  procedure_key integer NOT NULL REFERENCES dim_procedure,             -- the procedure
  PRIMARY KEY (encounter_id, procedure_key));                          -- each procedure once per visit
