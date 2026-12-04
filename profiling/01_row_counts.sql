-- 01_row_counts.sql: how many rows each clinical table holds.
-- Output: results/profiling/01_row_counts.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT 'specialties' AS table_name, count(*) AS row_count FROM specialties   -- reference table
UNION ALL SELECT 'departments', count(*) FROM departments                    -- reference table
UNION ALL SELECT 'providers',   count(*) FROM providers                      -- reference table
UNION ALL SELECT 'patients',    count(*) FROM patients                       -- one row per patient ID
UNION ALL SELECT 'encounters',  count(*) FROM encounters                     -- one row per visit
UNION ALL SELECT 'diagnoses',   count(*) FROM diagnoses                      -- many per encounter
UNION ALL SELECT 'procedures',  count(*) FROM procedures                     -- many per encounter
UNION ALL SELECT 'billing',     count(*) FROM billing                        -- one or more per encounter
ORDER BY row_count DESC;                                                     -- biggest table first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/01_row_counts.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/01_row_counts.csv'
