-- 14_column_profile.sql: one row per column of every table: values, NULLs, distinct, smallest,
-- largest, shortest, longest and three most common. Names and NPIs show as (hidden): the data
-- is treated as real, so no person can be identified from this file.
-- Author: Ekua Micah Abakah-Paintsil | Output: results/14_column_profile.csv
-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
SET search_path TO clinical;  -- tables are found in the clinical schema
WITH v AS (                                                        -- every value of every column
  SELECT t.tbl, kv.key AS col, kv.value AS val                     -- table, column, value (as JSON)
  FROM (SELECT 'specialties' AS tbl, to_jsonb(x) AS j FROM specialties x  -- every row of every table as JSON
        UNION ALL SELECT 'departments', to_jsonb(x) FROM departments x       -- departments
        UNION ALL SELECT 'providers', to_jsonb(x) FROM providers x           -- providers
        UNION ALL SELECT 'patients', to_jsonb(x) FROM patients x             -- patients
        UNION ALL SELECT 'encounters', to_jsonb(x) FROM encounters x         -- visits
        UNION ALL SELECT 'diagnoses', to_jsonb(x) FROM diagnoses x           -- diagnoses
        UNION ALL SELECT 'procedures', to_jsonb(x) FROM procedures x         -- procedures
        UNION ALL SELECT 'billing', to_jsonb(x) FROM billing x) t            -- bills
  CROSS JOIN LATERAL jsonb_each(t.j) kv),                         -- split each row into columns
freq AS (                                                          -- how often each value occurs
  SELECT tbl, col, val, count(*) AS n,                             -- one row per distinct value
         row_number() OVER (PARTITION BY tbl, col  -- number values within each column...
           ORDER BY (val = 'null'::jsonb), count(*) DESC) AS rk    -- rank by frequency, NULL last
  FROM v GROUP BY tbl, col, val),  -- one row per column value
profile AS (                                                       -- the profile, before hiding
SELECT tbl AS table_name, col AS column_name,                      -- which column
  col IN ('first_name', 'last_name', 'full_name', 'npi') AS hide,  -- columns that identify a person
  sum(n) AS total_rows,                                            -- rows in the table
  coalesce(sum(n) FILTER (WHERE val = 'null'::jsonb), 0) AS nulls, -- empty values
  count(*) FILTER (WHERE val <> 'null'::jsonb) AS distinct_values, -- different values seen
  CASE WHEN bool_and(jsonb_typeof(val) IN ('number', 'null'))     -- numbers compare as numbers...
       THEN (min((val #>> '{}')::numeric) FILTER (WHERE jsonb_typeof(val) = 'number'))::text  -- smallest number
       ELSE min(val #>> '{}') END AS min_value,                    -- ...text and dates as text
  CASE WHEN bool_and(jsonb_typeof(val) IN ('number', 'null'))  -- same test for the largest value
       THEN (max((val #>> '{}')::numeric) FILTER (WHERE jsonb_typeof(val) = 'number'))::text  -- largest number
       ELSE max(val #>> '{}') END AS max_value,                    -- largest value
  min(length(val #>> '{}')) AS shortest,                           -- shortest value, in characters
  max(length(val #>> '{}')) AS longest,                            -- longest value, in characters
  string_agg((val #>> '{}') || ' (' || n || ')', ' | ' ORDER BY rk)  -- join values as "value (count)"...
    FILTER (WHERE rk <= 3 AND val <> 'null'::jsonb) AS top_3_values -- most common, with counts
FROM freq  -- read the frequency table
GROUP BY tbl, col)                                                 -- one result row per column
SELECT table_name, column_name, total_rows, nulls, distinct_values, -- counts are safe to share
  CASE WHEN hide THEN '(hidden)' ELSE min_value END AS min_value,   -- no real names or NPIs...
  CASE WHEN hide THEN '(hidden)' ELSE max_value END AS max_value,   -- ...in the smallest or largest
  shortest, longest,                                                -- lengths reveal nothing
  CASE WHEN hide THEN '(hidden)' ELSE top_3_values END AS top_3_values  -- ...or the most common
FROM profile ORDER BY table_name, column_name;                      -- alphabetical
-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/14_column_profile.csv
\echo 'Saved results/14_column_profile.csv'
