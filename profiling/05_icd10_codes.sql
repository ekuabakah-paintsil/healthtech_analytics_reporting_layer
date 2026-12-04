-- 05_icd10_codes.sql: ICD-10 codes are "entered by hand in more than one system".
-- Part A groups codes by written format. Part B finds one condition written several ways.
-- Output: results/profiling/05a_icd10_formats.csv, results/profiling/05b_icd10_spellings.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

-- Part A: what shapes do the codes come in?
SELECT CASE                                                          -- label each code's shape
         WHEN icd10_code IS NULL THEN 'NULL'                         -- missing
         WHEN icd10_code <> trim(icd10_code) THEN 'leading/trailing spaces'  -- code has spaces around it
         WHEN icd10_code ~ '^[A-Z][0-9]{2}$' THEN 'A00 (category, no dot)'  -- letter + 2 digits, e.g. A09
         WHEN icd10_code ~ '^[A-Z][0-9]{2}\.[0-9A-Z]{1,4}$' THEN 'A00.0 (with dot)'  -- standard form, e.g. B50.9
         WHEN icd10_code ~ '^[A-Z][0-9]{2}[0-9A-Z]{1,4}$' THEN 'A000 (dot missing)'  -- same code written without the dot, e.g. B509
         WHEN icd10_code ~ '^[a-z]' THEN 'lowercase letter'  -- starts with a small letter
         ELSE 'other'                                                -- anything unexpected
       END AS code_format,  -- name the result column
       count(*) AS row_count,                                        -- rows in this shape
       min(icd10_code) AS example_code                               -- one example to look at
FROM diagnoses  -- read every diagnoses row
GROUP BY 1                                                           -- one row per shape
ORDER BY row_count DESC;                                             -- most common first
-- Run it again and save the result as a CSV (overwritten each run).
\g (format=csv) results/profiling/05a_icd10_formats.csv

-- Part B: codes that are the same once case, spaces and dots are removed.
SELECT upper(replace(trim(icd10_code), '.', '')) AS normalised_code, -- strip the differences
       count(DISTINCT icd10_code) AS spellings,                      -- how many ways it is written
       string_agg(DISTINCT icd10_code, ' | ') AS spellings_seen,      -- the actual spellings
       count(DISTINCT icd10_description) AS descriptions,            -- descriptions used for it
       count(*) AS row_count                                         -- rows affected
FROM diagnoses  -- read every diagnoses row
GROUP BY 1                                                           -- one row per condition
HAVING count(DISTINCT icd10_code) > 1 OR count(DISTINCT icd10_description) > 1  -- keep conditions written more than one way
ORDER BY row_count DESC;                                             -- biggest impact first
-- Run it again and save the result as a CSV (overwritten each run).
\g (format=csv) results/profiling/05b_icd10_spellings.csv

-- Confirm on screen where the results went.
\echo 'Saved results/profiling/05a_icd10_formats.csv and results/profiling/05b_icd10_spellings.csv'
