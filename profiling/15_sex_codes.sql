-- 15_sex_codes.sql: patients.sex is "free text, coded differently by different
-- systems". Maps every spelling to one standard code and shows the mapping used,
-- so the reporting layer can apply the same rule.
-- Output: results/profiling/15_sex_codes.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT coalesce(sex, '<NULL>') AS value_in_data,                 -- the code as recorded
       CASE                                                       -- the standard code it maps to
         WHEN upper(trim(sex)) IN ('M', 'MALE')   THEN 'M'        -- letter or word
         WHEN upper(trim(sex)) IN ('F', 'FEMALE') THEN 'F'  -- letter or word
         WHEN trim(sex) = '1' THEN 'M (assumed: 1 = male)'        -- numeric code: an assumption
         WHEN trim(sex) = '2' THEN 'F (assumed: 2 = female)'      -- that needs confirming
         WHEN upper(trim(sex)) = 'U' THEN 'U (unknown, recorded)' -- system said "unknown"
         WHEN sex IS NULL THEN 'missing'                          -- nothing recorded at all
         ELSE 'UNMAPPED'                                          -- any spelling not covered above
       END AS standard_code,  -- name the result column
       count(*) AS patients,                                      -- patients with this code
       round(100.0 * count(*) / sum(count(*)) OVER (), 2) AS pct  -- share of all patients
FROM patients  -- read every patients row
GROUP BY sex                                                      -- one row per spelling
ORDER BY standard_code, patients DESC;                            -- spellings of one code together

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/15_sex_codes.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/15_sex_codes.csv'
