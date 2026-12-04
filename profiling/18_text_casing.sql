-- 18_text_casing.sql: the same word written in different cases ("Kofi" / "KOFI")
-- counts as two different values in a GROUP BY or DISTINCT. Counts each style of
-- writing in the free-text name and place columns.
-- Output: results/profiling/18_text_casing.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT col AS column_name,                                                    -- which column
       count(*) AS total_rows,                                                -- values checked
       count(*) FILTER (WHERE val = upper(val) AND val <> lower(val)) AS all_caps,      -- KOFI
       count(*) FILTER (WHERE val = lower(val) AND val <> upper(val)) AS all_lower,     -- kofi
       count(*) FILTER (WHERE val = initcap(val)) AS title_case,              -- Kofi
       count(*) FILTER (WHERE val <> trim(val)) AS extra_spaces,              -- " Kofi" or "Kofi "
       count(DISTINCT val) AS distinct_as_written,                            -- spellings as stored
       count(DISTINCT lower(trim(val))) AS distinct_ignoring_case             -- after tidying
FROM (                                                                        -- stack the text columns
      SELECT 'patients.first_name' AS col, first_name AS val FROM patients  -- add patients.first_name to the list
      UNION ALL SELECT 'patients.last_name', last_name FROM patients  -- add patients.last_name to the list
      UNION ALL SELECT 'patients.city', city FROM patients  -- add patients.city to the list
      UNION ALL SELECT 'providers.full_name', full_name FROM providers  -- add providers.full_name to the list
      UNION ALL SELECT 'departments.department_name', department_name FROM departments  -- add departments.department_name to the list
      UNION ALL SELECT 'departments.hospital_name', hospital_name FROM departments  -- add departments.hospital_name to the list
     ) AS v  -- end of the stacked list
WHERE val IS NOT NULL                                                         -- NULLs are in file 02
GROUP BY col                                                                  -- one row per column
ORDER BY col;                                                                 -- alphabetical

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/18_text_casing.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/18_text_casing.csv'
