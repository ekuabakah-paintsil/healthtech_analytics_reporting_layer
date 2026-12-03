-- 07_bridges.sql: links each visit to its conditions and procedures, each pair once.
-- Repeated rows (F-11) and the two spellings of a code (F-03) collapse to one bridge row.
-- The bridges were emptied in 06, so running the load twice gives the same rows.

SET search_path TO reporting, clinical;  -- write to reporting, read from clinical

INSERT INTO bridge_encounter_diagnosis (encounter_id, diagnosis_key, is_primary)  -- visit, condition, primary flag
SELECT d.encounter_id, dg.diagnosis_key,                       -- visit and condition
       bool_or(d.is_primary)                                   -- primary if any of its rows says so
FROM diagnoses d                                               -- every diagnosis row
JOIN dim_diagnosis dg                                          -- matched to its tidied code
  ON dg.icd10_code = CASE WHEN length(upper(replace(trim(d.icd10_code), '.', ''))) > 3  -- tidied code: no dot or spaces...
                          THEN left(upper(replace(trim(d.icd10_code), '.', '')), 3) || '.'  -- ...dot put back after 3 characters...
                               || substr(upper(replace(trim(d.icd10_code), '.', '')), 4)  -- ...for codes longer than 3
                          ELSE upper(replace(trim(d.icd10_code), '.', '')) END  -- same rule as 04
JOIN fact_encounter f ON f.encounter_id = d.encounter_id       -- only visits that exist
GROUP BY d.encounter_id, dg.diagnosis_key;                     -- one row per visit and condition

INSERT INTO bridge_encounter_procedure (encounter_id, procedure_key)  -- visit and procedure columns
SELECT DISTINCT p.encounter_id, dp.procedure_key               -- visit and procedure, once
FROM procedures p                                              -- every procedure row
JOIN dim_procedure dp ON dp.cpt_code = trim(p.cpt_code)        -- matched to its code
JOIN fact_encounter f ON f.encounter_id = p.encounter_id;      -- only visits that exist
