-- q2_diagnosis_procedure_pairs.sql
-- Question 2: what conditions and treatments go together?
-- The most common diagnosis-and-procedure combinations, network-wide.
-- Answered against the clinical schema as it is.
-- Choices made (record in the findings memo):
--   * A pair = a diagnosis and a procedure recorded on the SAME encounter. The schema
--     does not link a procedure to the diagnosis it treated, so this is co-occurrence.
--   * ICD-10 codes are tidied first (I509 and I50.9 are the same condition).
--   * Each pair is counted once per encounter (DISTINCT), so repeated rows and the
--     diagnoses x procedures fan-out cannot inflate the count.
--   * All diagnoses count, not only the primary one.
-- Output: results/questions/q2_diagnosis_procedure_pairs.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long the query takes.
\timing on
-- Print the whole result without pausing.
\pset pager off
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

WITH dx AS (                                                       -- one row per visit and condition
  SELECT DISTINCT encounter_id,                                    -- the visit
         upper(replace(trim(icd10_code), '.', '')) AS icd10,       -- tidied code (no dot, no spaces)
         icd10_description                                         -- what the code means
  FROM diagnoses),  -- from every diagnosis row
px AS (                                                            -- one row per visit and procedure
  SELECT DISTINCT encounter_id, cpt_code, cpt_description          -- the visit and its procedure
  FROM procedures)  -- from every procedure row
SELECT dx.icd10, dx.icd10_description,                             -- the condition
       px.cpt_code, px.cpt_description,                            -- the treatment
       count(*) AS encounters_with_both                            -- visits where both were recorded
FROM dx JOIN px USING (encounter_id)                               -- pair them up within each visit
GROUP BY 1, 2, 3, 4                                                -- one row per pair
ORDER BY encounters_with_both DESC,                                -- most common first,
         dx.icd10, px.cpt_code                                     -- ties in code order
LIMIT 25;                                                          -- top 25 pairs

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/questions/q2_diagnosis_procedure_pairs.csv
-- Confirm on screen where the result went.
\echo 'Saved results/questions/q2_diagnosis_procedure_pairs.csv'
