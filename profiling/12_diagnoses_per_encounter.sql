-- 12_diagnoses_per_encounter.sql: each encounter would normally have exactly one
-- primary diagnosis. Counts encounters by how many primary diagnoses they have.
-- Output: results/profiling/12_diagnoses_per_encounter.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT CASE WHEN total = 0 THEN 'no diagnoses at all'            -- visit with nothing recorded
            WHEN primaries = 0 THEN 'diagnoses but no primary'     -- no main reason for the visit
            WHEN primaries = 1 THEN 'exactly one primary'          -- the expected case
            ELSE 'more than one primary'                           -- two "main" reasons
       END AS primary_diagnosis_status,  -- name the result column
       count(*) AS encounters,                                     -- visits in this group
       round(100.0 * count(*) / sum(count(*)) OVER (), 2) AS pct   -- share of all visits
FROM (SELECT e.encounter_id,                                       -- one row per visit
             count(d.diagnosis_id) AS total,                       -- all its diagnoses
             count(*) FILTER (WHERE d.is_primary) AS primaries     -- its primary diagnoses
      FROM encounters e LEFT JOIN diagnoses d USING (encounter_id) -- keep visits with none
      GROUP BY e.encounter_id) AS per_visit  -- one row per visit
GROUP BY 1                                                         -- one row per status
ORDER BY encounters DESC;                                          -- most common first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/12_diagnoses_per_encounter.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/12_diagnoses_per_encounter.csv'
