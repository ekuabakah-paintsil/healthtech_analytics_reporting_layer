-- 08_indexes.sql: indexes on the columns the questions join and filter on.
-- PostgreSQL indexes primary keys automatically but NOT foreign keys, so each foreign key
-- column that is used in a join gets its own index here.

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Create the indexes in the reporting schema.
SET search_path TO reporting;  -- tables are found in the reporting schema

CREATE INDEX ON fact_encounter (specialty_key, admission_date_key);   -- Q1 and Q3: by specialty and date
CREATE INDEX ON fact_encounter (patient_key);                         -- visits of one patient
CREATE INDEX ON fact_encounter (provider_key);                        -- visits of one provider version
CREATE INDEX ON fact_encounter (department_key);                      -- visits of one department
CREATE INDEX ON fact_billing (specialty_key, billed_date_key);        -- Q4: by specialty and month
CREATE INDEX ON fact_billing (encounter_id);                          -- bills of one visit
CREATE INDEX ON bridge_encounter_diagnosis (diagnosis_key);           -- visits with one condition
CREATE INDEX ON bridge_encounter_procedure (procedure_key);           -- visits with one procedure
CREATE INDEX ON dim_provider (provider_id, valid_from);               -- find the version valid on a date
