-- 05_fact_encounter.sql: the central fact table. Grain: ONE ROW PER VISIT (encounter).
-- Points at every dimension and carries the visit's flags, worked out once at load time
-- so the questions do not have to.

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Create the table in the reporting schema.
SET search_path TO reporting;  -- tables are created in the reporting schema

CREATE TABLE fact_encounter (                                          -- one row per visit
  encounter_id           integer PRIMARY KEY,                          -- visit ID from the clinical schema
  patient_key            integer NOT NULL REFERENCES dim_patient,      -- who
  provider_key           integer NOT NULL REFERENCES dim_provider,     -- which provider version, on that date
  specialty_key          integer NOT NULL REFERENCES dim_specialty,    -- specialty written on the visit
  department_key         integer NOT NULL REFERENCES dim_department,   -- 0 = unknown (before July 2025)
  admission_date_key     date    NOT NULL REFERENCES dim_date,         -- day admitted
  discharge_date_key     date    REFERENCES dim_date,                  -- day discharged; NULL = never closed
  visit_type             text    NOT NULL  -- type of visit, required
                         CHECK (visit_type IN ('outpatient', 'inpatient', 'emergency')),  -- allowed values only
  admission_source       text,                                         -- as recorded
  discharge_disposition  text,                                         -- as recorded (home, expired, and so on)
  length_of_stay_days    integer,                                      -- discharge minus admission, in days
  is_closed              boolean NOT NULL,                             -- has a discharge date
  has_clinical_record    boolean NOT NULL,                             -- has a diagnosis, procedure or bill
  readmitted_literal     boolean NOT NULL,                             -- brief's wording: any visit, 0-30 days
  is_index_stay_standard boolean NOT NULL,                             -- counts as a discharge, standard rules
  readmitted_standard    boolean NOT NULL,                             -- standard rules: unplanned, 1-30 days
  CHECK (NOT readmitted_standard OR is_index_stay_standard));          -- only index stays can be readmitted
