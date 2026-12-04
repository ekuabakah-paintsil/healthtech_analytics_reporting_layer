-- 06_copies_that_disagree.sql: facts stored in more than one place. Compares each
-- copy with its source. A disagreement is not automatically an error: the provider's
-- department is only the CURRENT one, so a past visit elsewhere may be correct.
-- Output: results/profiling/06_copies_that_disagree.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT 'encounter specialty vs provider specialty' AS comparison,      -- denormalised copy
       count(*) AS rows_compared,                                       -- visits with a known provider
       count(*) FILTER (WHERE e.specialty_id = p.specialty_id) AS agree,  -- both copies say the same specialty
       count(*) FILTER (WHERE e.specialty_id <> p.specialty_id) AS disagree,  -- the copies name different specialties
       count(*) FILTER (WHERE e.specialty_id IS NULL OR p.specialty_id IS NULL) AS cannot_compare  -- one side empty, nothing to compare
FROM encounters e JOIN providers p USING (provider_id)                 -- only visits whose provider exists
UNION ALL  -- stack the next check underneath
SELECT 'encounter department vs provider current department',          -- history vs current value
       count(*),  -- visits compared
       count(*) FILTER (WHERE e.department_id = p.department_id),  -- department matches provider's current one
       count(*) FILTER (WHERE e.department_id <> p.department_id),  -- department differs from current one
       count(*) FILTER (WHERE e.department_id IS NULL OR p.department_id IS NULL)  -- department empty on either side
FROM encounters e JOIN providers p USING (provider_id)  -- only visits whose provider exists
UNION ALL  -- stack the next check underneath
SELECT 'department hospital_name vs other rows with same hospital_id',  -- name repeated per row
       count(*),  -- departments compared
       count(*) FILTER (WHERE n.names = 1),                             -- hospital has one name
       count(*) FILTER (WHERE n.names > 1),                             -- hospital has several names
       count(*) FILTER (WHERE d.hospital_id IS NULL)  -- department with no hospital
FROM departments d  -- every department row...
LEFT JOIN (SELECT hospital_id, count(DISTINCT hospital_name) AS names   -- names per hospital
           FROM departments GROUP BY hospital_id) n USING (hospital_id);  -- ...matched to its hospital's name count

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/06_copies_that_disagree.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/06_copies_that_disagree.csv'
