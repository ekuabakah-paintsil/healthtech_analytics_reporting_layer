-- q3b_readmission_rate_standard.sql
-- Question 3, STANDARD-STYLE version: closes the holes in the brief's wording, the way
-- hospital readmission measures usually do. Compare with q3 (literal version).
-- Rules:
--   * Index stay = an INPATIENT visit with a valid discharge (not before admission).
--   * Not judged: patients who died, left against advice, or were transferred out.
--   * Not judged: discharges in the last 30 days of the data (their return is unseen).
--   * Readmission = an INPATIENT or EMERGENCY visit 1 to 30 days after discharge.
--     Day 0 is treated as a transfer, not a return.
--   * Stays marked planned_readmission stay in the count but cannot be "readmitted".
-- Output: results/questions/q3b_readmission_rate_standard.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long the query takes.
\timing on
-- Print the whole result without pausing.
\pset pager off
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

WITH stays AS (                                                      -- index stays that can be judged
  SELECT encounter_id, patient_id, specialty_id, discharge_date, discharge_disposition  -- the columns needed
  FROM encounters                                                    -- from every visit, keep...
  WHERE visit_type = 'inpatient'                                     -- ...inpatient stays...
    AND discharge_date >= admission_date                             -- ...with a valid discharge date...
    AND discharge_disposition NOT IN ('expired', 'against_advice', 'transferred')  -- ...that ended normally...
    AND discharge_date <= (SELECT max(admission_date) FROM encounters) - 30),  -- ...with 30 days of follow-up
readmitted AS (                                                      -- stays followed by an unplanned return
  SELECT st.encounter_id FROM stays st                               -- a stay is kept when...
  WHERE st.discharge_disposition <> 'planned_readmission'            -- ...the return was not planned...
    AND EXISTS (SELECT 1 FROM encounters n                           -- ...and another visit exists...
                WHERE n.patient_id = st.patient_id                   -- ...for the same patient...
                  AND n.visit_type IN ('inpatient', 'emergency')     -- ...as an admission or ER visit...
                  AND n.admission_date - st.discharge_date BETWEEN 1 AND 30))  -- ...1-30 days later
SELECT coalesce(s.specialty_name, 'ALL SPECIALTIES') AS specialty,   -- name, or the network total
       count(*) AS index_stays,                                      -- stays judged
       count(r.encounter_id) AS readmissions,                        -- back within 1-30 days
       round(100.0 * count(r.encounter_id) / count(*), 2) AS readmission_rate_pct  -- as % of stays
FROM stays st                                                        -- every index stay...
LEFT JOIN readmitted r USING (encounter_id)                          -- ...marked if it was readmitted...
JOIN specialties s ON s.specialty_id = st.specialty_id               -- ...with its specialty name
GROUP BY ROLLUP (s.specialty_name)                                   -- per specialty, plus a total row
ORDER BY (s.specialty_name IS NULL), readmission_rate_pct DESC;      -- specialties first, total last

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/questions/q3b_readmission_rate_standard.csv
-- Confirm on screen where the result went.
\echo 'Saved results/questions/q3b_readmission_rate_standard.csv'
