-- 04_coded_values.sql: every distinct value in the short coded text columns, with
-- counts. Answers "which values are free text?" Brackets make stray spaces visible.
-- Output: results/profiling/04_coded_values.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT col AS column_name,                                    -- which column the value came from
       '[' || coalesce(val, '<NULL>') || ']' AS value_shown,  -- value in brackets; NULL labelled
       length(val) AS value_length,                           -- length exposes hidden spaces
       count(*) AS row_count                                  -- how many rows hold this value
FROM (                                                        -- stack the coded columns into one list
      SELECT 'patients.sex' AS col, sex AS val FROM patients  -- add patients.sex to the list
      UNION ALL SELECT 'encounters.visit_type', visit_type FROM encounters  -- add encounters.visit_type to the list
      UNION ALL SELECT 'encounters.admission_source', admission_source FROM encounters  -- add encounters.admission_source to the list
      UNION ALL SELECT 'encounters.discharge_disposition', discharge_disposition FROM encounters  -- add encounters.discharge_disposition to the list
      UNION ALL SELECT 'billing.payer_type', payer_type FROM billing  -- add billing.payer_type to the list
      UNION ALL SELECT 'billing.payment_status', payment_status FROM billing  -- add billing.payment_status to the list
      UNION ALL SELECT 'patients.region', region FROM patients  -- add patients.region to the list
      UNION ALL SELECT 'specialties.specialty_name', specialty_name FROM specialties  -- add specialties.specialty_name to the list
     ) AS v  -- end of the stacked list
GROUP BY col, val                                             -- one row per distinct value
ORDER BY col, lower(trim(val)), row_count DESC;               -- near-identical spellings sit together

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/04_coded_values.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/04_coded_values.csv'
