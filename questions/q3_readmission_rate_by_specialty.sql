-- q3_readmission_rate_by_specialty.sql
-- Question 3: which specialties keep readmitting patients? LITERAL version: the brief's
-- wording, "a discharge followed by a new encounter for the same patient within 30 days".
-- Choices made (each is a "hole" in the definition, for the findings memo):
--   * Every encounter with a discharge_date is a discharge, of any visit type and any
--     discharge disposition (including died, transferred, planned return).
--   * Any later encounter of any type counts as the "new encounter".
--   * Readmitted = a later visit admitted 0 to 30 days after the discharge date. Day 0
--     counts. Visits on the same date are ordered by encounter_id (no times exist).
--   * Credited to the specialty of the discharging visit. Unclosed visits are left out.
-- See q3b for the standard-style version that closes these holes.
-- Output: results/questions/q3_readmission_rate_by_specialty.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long the query takes.
\timing on
-- Print the whole result without pausing.
\pset pager off
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

WITH discharges AS (                                                 -- every closed visit
  SELECT encounter_id, patient_id, specialty_id, admission_date, discharge_date  -- the columns needed
  FROM encounters WHERE discharge_date IS NOT NULL),                 -- unclosed visits cannot be judged
readmitted AS (                                                      -- discharges followed by a return
  SELECT d.encounter_id FROM discharges d                            -- a discharge is kept when...
  WHERE EXISTS (SELECT 1 FROM encounters n                           -- ...another visit exists...
                WHERE n.patient_id = d.patient_id                    -- ...for the same patient...
                  AND (n.admission_date, n.encounter_id)  -- compare (date, ID) pairs...
                    > (d.admission_date, d.encounter_id)             -- ...that came after this one...
                  AND n.admission_date - d.discharge_date BETWEEN 0 AND 30))  -- ...0-30 days after discharge
SELECT coalesce(s.specialty_name, 'ALL SPECIALTIES') AS specialty,   -- name, or the network total
       count(*) AS discharges,                                       -- closed visits
       count(r.encounter_id) AS readmissions,                        -- followed by a visit within 30 days
       round(100.0 * count(r.encounter_id) / count(*), 2) AS readmission_rate_pct  -- as % of discharges
FROM discharges d                                                    -- every discharge...
LEFT JOIN readmitted r USING (encounter_id)                          -- ...marked if it was readmitted...
JOIN specialties s ON s.specialty_id = d.specialty_id                -- ...with its specialty name
GROUP BY ROLLUP (s.specialty_name)                                   -- per specialty, plus a total row
ORDER BY (s.specialty_name IS NULL), readmission_rate_pct DESC;      -- specialties first, total last

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/questions/q3_readmission_rate_by_specialty.csv
-- Confirm on screen where the result went.
\echo 'Saved results/questions/q3_readmission_rate_by_specialty.csv'
