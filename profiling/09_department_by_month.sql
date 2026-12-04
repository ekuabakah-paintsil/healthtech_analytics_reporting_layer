-- 09_department_by_month.sql: encounters.department_id was "added in a system upgrade
-- partway through the extract window". Month by month, how often is it empty? The month
-- the empties stop is the upgrade date, and the evidence for what history is lost.
-- Output: results/profiling/09_department_by_month.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT date_trunc('month', admission_date)::date AS month,                 -- first day of the month
       count(*) AS encounters,                                              -- visits that month
       count(*) FILTER (WHERE department_id IS NULL) AS department_empty,  -- visits with no department
       round(100.0 * count(*) FILTER (WHERE department_id IS NULL)  -- empty visits as a share...
             / count(*), 1) AS empty_pct                                    -- share with no department
FROM encounters  -- read every encounters row
GROUP BY 1                                                                  -- one row per month
ORDER BY 1;                                                                 -- in date order

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/09_department_by_month.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/09_department_by_month.csv'
