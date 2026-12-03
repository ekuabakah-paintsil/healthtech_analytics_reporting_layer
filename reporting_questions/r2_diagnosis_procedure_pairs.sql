-- r2_diagnosis_procedure_pairs.sql
-- Question 2 against the REPORTING LAYER: the 25 most common diagnosis + procedure pairs.
-- Reads the pre-computed pair counts (built by the load from the bridges, each pair once
-- per visit, codes already tidied). Same answer as q2; codes now show the dot (I50.9).
-- Output: results/reporting_questions/r2_diagnosis_procedure_pairs.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long the query takes.
\timing on
-- Print the whole result without pausing.
\pset pager off

SELECT d.icd10_code AS icd10, d.icd10_description,            -- the condition
       p.cpt_code, p.cpt_description,                         -- the treatment
       a.encounters_with_both                                 -- visits where both were recorded
FROM reporting.agg_dx_px_pair a                               -- pre-computed by the load
JOIN reporting.dim_diagnosis d USING (diagnosis_key)          -- condition code and description
JOIN reporting.dim_procedure p USING (procedure_key)          -- procedure code and description
ORDER BY a.encounters_with_both DESC,                         -- most common first,
         replace(d.icd10_code, '.', ''), p.cpt_code           -- ties in code order (as q2)
LIMIT 25;                                                     -- top 25 pairs

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/reporting_questions/r2_diagnosis_procedure_pairs.csv
-- Confirm on screen where the result went.
\echo 'Saved results/reporting_questions/r2_diagnosis_procedure_pairs.csv'
