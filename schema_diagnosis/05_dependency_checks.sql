-- 05_dependency_checks.sql: normal-form test. If column X decides column Y
-- (X -> Y), every X value should come with exactly one Y. Storing Y next to X lets
-- them contradict; this counts the X values that already map to more than one Y.
-- Output: schema_diagnosis_results/05_dependency_checks.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT 'departments: hospital_id -> hospital_name' AS dependency,     -- name repeated per department
       count(*) AS x_values, count(*) FILTER (WHERE k > 1) AS x_values_with_several_y  -- X values, and how many break the rule
FROM (SELECT hospital_id, count(DISTINCT hospital_name) AS k FROM departments GROUP BY 1) t  -- distinct names per hospital
UNION ALL SELECT 'patients: city -> region', count(*), count(*) FILTER (WHERE k > 1)          -- region should follow city
FROM (SELECT lower(trim(city)), count(DISTINCT region) AS k FROM patients GROUP BY 1) t  -- distinct regions per city
UNION ALL SELECT 'diagnoses: icd10_code -> icd10_description', count(*), count(*) FILTER (WHERE k > 1)  -- code as written
FROM (SELECT icd10_code, count(DISTINCT icd10_description) AS k FROM diagnoses GROUP BY 1) t  -- distinct descriptions per code
UNION ALL SELECT 'diagnoses: tidied icd10_code -> icd10_code as written', count(*), count(*) FILTER (WHERE k > 1)  -- spellings per code
FROM (SELECT upper(replace(trim(icd10_code), '.', '')), count(DISTINCT icd10_code) AS k FROM diagnoses GROUP BY 1) t  -- distinct spellings per tidied code
UNION ALL SELECT 'procedures: cpt_code -> cpt_description', count(*), count(*) FILTER (WHERE k > 1)      -- description repeated per row
FROM (SELECT cpt_code, count(DISTINCT cpt_description) AS k FROM procedures GROUP BY 1) t  -- distinct descriptions per code
UNION ALL SELECT 'encounters: provider_id -> specialty_id', count(*), count(*) FILTER (WHERE k > 1)      -- is the copy fixed per provider?
FROM (SELECT provider_id, count(DISTINCT specialty_id) AS k FROM encounters GROUP BY 1) t  -- distinct specialties per provider
UNION ALL SELECT 'encounters: provider_id -> department_id', count(*), count(*) FILTER (WHERE k > 1)     -- did providers move department?
FROM (SELECT provider_id, count(DISTINCT department_id) AS k FROM encounters GROUP BY 1) t  -- distinct departments per provider
UNION ALL SELECT 'specialties: specialty_name -> specialty_id', count(*), count(*) FILTER (WHERE k > 1)  -- one name, several IDs?
FROM (SELECT lower(trim(specialty_name)), count(DISTINCT specialty_id) AS k FROM specialties GROUP BY 1) t  -- distinct IDs per name
ORDER BY x_values_with_several_y DESC;                                -- broken dependencies first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) schema_diagnosis_results/05_dependency_checks.csv
-- Confirm on screen where the result went.
\echo 'Saved schema_diagnosis_results/05_dependency_checks.csv'
