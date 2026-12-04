-- 11_duplicates.sql: "what only looks unique?" Every primary key is unique, but the
-- same real thing can still appear twice under different IDs.
-- Output: results/profiling/11_duplicates.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT 'patients: same name and date of birth' AS check_name,         -- one person, two IDs?
       count(*) AS duplicate_groups, coalesce(sum(n - 1), 0) AS extra_rows  -- groups, and rows beyond the first
FROM (SELECT count(*) AS n FROM patients  -- patients grouped by...
      GROUP BY lower(trim(first_name)), lower(trim(last_name)), date_of_birth  -- ...name (ignoring case/spaces) and birth date
      HAVING count(*) > 1) g  -- keep groups that occur more than once
UNION ALL  -- stack the next check underneath
SELECT 'diagnoses: same encounter, code and date', count(*), coalesce(sum(n - 1), 0)  -- same diagnosis entered twice?
FROM (SELECT count(*) AS n FROM diagnoses  -- diagnoses grouped by...
      GROUP BY encounter_id, upper(replace(trim(icd10_code), '.', '')), diagnosed_at  -- ...visit, tidied code and date
      HAVING count(*) > 1) g  -- keep groups that occur more than once
UNION ALL  -- stack the next check underneath
SELECT 'procedures: same encounter, code and date', count(*), coalesce(sum(n - 1), 0) -- same procedure entered twice?
FROM (SELECT count(*) AS n FROM procedures  -- procedures grouped by...
      GROUP BY encounter_id, cpt_code, performed_at  -- ...visit, code and date
      HAVING count(*) > 1) g  -- keep groups that occur more than once
UNION ALL  -- stack the next check underneath
SELECT 'billing: same encounter, amount and date', count(*), coalesce(sum(n - 1), 0)  -- same bill sent twice?
FROM (SELECT count(*) AS n FROM billing  -- bills grouped by...
      GROUP BY encounter_id, charge_amount, billed_at  -- ...visit, amount and date
      HAVING count(*) > 1) g  -- keep groups that occur more than once
UNION ALL  -- stack the next check underneath
SELECT 'providers: same NPI', count(*), coalesce(sum(n - 1), 0)                       -- NPI should identify one provider
FROM (SELECT count(*) AS n FROM providers WHERE npi IS NOT NULL  -- providers that have an NPI...
      GROUP BY npi HAVING count(*) > 1) g;  -- ...grouped by NPI, kept if shared

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/11_duplicates.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/11_duplicates.csv'
