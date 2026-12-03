-- r1_specialty_volume_by_month.sql
-- Question 1 against the REPORTING LAYER: visits and distinct patients per month,
-- specialty and visit type. Reads the pre-computed summary table (built by the load),
-- so it reads about 900 rows instead of every visit. Same answer as q1.
-- Output: results/reporting_questions/r1_specialty_volume_by_month.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long the query takes.
\timing on
-- Print the whole result without pausing.
\pset pager off

SELECT a.month_start AS month,                                -- first day of the admission month
       s.specialty_name,                                      -- specialty written on the visit
       a.visit_type,                                          -- outpatient / inpatient / emergency
       a.encounters,                                          -- visits in this group
       a.distinct_patients                                    -- different patients in this group
FROM reporting.agg_specialty_month a                          -- pre-computed by the load
JOIN reporting.dim_specialty s USING (specialty_key)          -- turn the key into a name
ORDER BY 1, 2, 3;                                             -- in date, then name, then type order

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/reporting_questions/r1_specialty_volume_by_month.csv
-- Confirm on screen where the result went.
\echo 'Saved results/reporting_questions/r1_specialty_volume_by_month.csv'
