-- r3b_readmission_rate_standard.sql
-- Question 3 (standard-style rules) against the REPORTING LAYER. Which visits are index
-- stays, and which were readmitted, was worked out once by the load and stored as flags.
-- Here we only count them. Same answer as q3b.
-- Output: results/reporting_questions/r3b_readmission_rate_standard.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long the query takes.
\timing on
-- Print the whole result without pausing.
\pset pager off

SELECT coalesce(s.specialty_name, 'ALL SPECIALTIES') AS specialty,          -- name, or the network total
       count(*) AS index_stays,                                             -- stays judged
       count(*) FILTER (WHERE f.readmitted_standard) AS readmissions,       -- flagged by the load
       round(100.0 * count(*) FILTER (WHERE f.readmitted_standard)
             / count(*), 2) AS readmission_rate_pct                         -- as % of stays
FROM reporting.fact_encounter f                                             -- every visit...
JOIN reporting.dim_specialty s USING (specialty_key)                        -- ...with its specialty name
WHERE f.is_index_stay_standard                                              -- only stays that are judged
GROUP BY ROLLUP (s.specialty_name)                                          -- per specialty, plus a total
ORDER BY (s.specialty_name IS NULL), readmission_rate_pct DESC;             -- specialties first, total last

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/reporting_questions/r3b_readmission_rate_standard.csv
-- Confirm on screen where the result went.
\echo 'Saved results/reporting_questions/r3b_readmission_rate_standard.csv'
