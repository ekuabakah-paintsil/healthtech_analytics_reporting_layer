-- 02_nulls_and_blanks.sql: for every column of every table, how many values are
-- NULL and how many are blank text (only spaces). Answers "what is NULL?".
-- Output: results/profiling/02_nulls_and_blanks.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT t.table_name,                                          -- which table
       kv.key AS column_name,                                 -- which column
       count(*) AS total_rows,                                -- rows checked
       count(*) FILTER (WHERE kv.value = 'null'::jsonb) AS null_count,   -- true NULLs
       count(*) FILTER (WHERE jsonb_typeof(kv.value) = 'string'          -- text values...
                          AND trim(kv.value #>> '{}') = '') AS blank_count, -- ...that are only spaces
       round(100.0 * count(*) FILTER (WHERE kv.value = 'null'::jsonb)  -- NULLs as a share of all rows...
             / count(*), 2) AS null_pct                       -- NULLs as a percentage
FROM (                                                        -- turn every row into JSON
      SELECT 'specialties' AS table_name, to_jsonb(x) AS j FROM specialties x  -- every specialties row as JSON
      UNION ALL SELECT 'departments', to_jsonb(x) FROM departments x  -- every departments row as JSON
      UNION ALL SELECT 'providers',   to_jsonb(x) FROM providers x  -- every providers row as JSON
      UNION ALL SELECT 'patients',    to_jsonb(x) FROM patients x  -- every patients row as JSON
      UNION ALL SELECT 'encounters',  to_jsonb(x) FROM encounters x  -- every encounters row as JSON
      UNION ALL SELECT 'diagnoses',   to_jsonb(x) FROM diagnoses x  -- every diagnoses row as JSON
      UNION ALL SELECT 'procedures',  to_jsonb(x) FROM procedures x  -- every procedures row as JSON
      UNION ALL SELECT 'billing',     to_jsonb(x) FROM billing x  -- every billing row as JSON
     ) AS t  -- end of the stacked list
CROSS JOIN LATERAL jsonb_each(t.j) AS kv                      -- one row per column value
GROUP BY t.table_name, kv.key                                 -- one result row per column
ORDER BY null_pct DESC, t.table_name, kv.key;                 -- emptiest columns first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/02_nulls_and_blanks.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/02_nulls_and_blanks.csv'
