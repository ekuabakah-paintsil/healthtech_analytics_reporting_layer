-- 07_date_ranges.sql: earliest and latest value of every date column. Shows the
-- extract window and any date far outside it (typos, placeholders, future dates).
-- Output: results/profiling/07_date_ranges.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT col AS date_column,                               -- which date column
       min(d) AS earliest,                               -- earliest value
       max(d) AS latest,                                 -- latest value
       count(d) AS non_null_values,                      -- how many values are filled in
       count(*) FILTER (WHERE d > current_date) AS after_today   -- dates in the future
FROM (                                                   -- stack every date column into one list
      SELECT 'providers.hired_at' AS col, hired_at AS d FROM providers  -- add providers.hired_at to the list
      UNION ALL SELECT 'patients.date_of_birth', date_of_birth FROM patients  -- add patients.date_of_birth to the list
      UNION ALL SELECT 'patients.registered_at', registered_at FROM patients  -- add patients.registered_at to the list
      UNION ALL SELECT 'encounters.admission_date', admission_date FROM encounters  -- add encounters.admission_date to the list
      UNION ALL SELECT 'encounters.discharge_date', discharge_date FROM encounters  -- add encounters.discharge_date to the list
      UNION ALL SELECT 'diagnoses.diagnosed_at', diagnosed_at FROM diagnoses  -- add diagnoses.diagnosed_at to the list
      UNION ALL SELECT 'procedures.performed_at', performed_at FROM procedures  -- add procedures.performed_at to the list
      UNION ALL SELECT 'billing.billed_at', billed_at FROM billing  -- add billing.billed_at to the list
     ) AS v  -- end of the stacked list
GROUP BY col                                             -- one row per date column
ORDER BY col;                                            -- alphabetical

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/07_date_ranges.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/07_date_ranges.csv'
