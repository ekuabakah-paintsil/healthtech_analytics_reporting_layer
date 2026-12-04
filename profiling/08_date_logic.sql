-- 08_date_logic.sql: dates that contradict each other within a record, such as a
-- discharge before its admission or a bill dated before the visit.
-- Output: results/profiling/08_date_logic.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT 'discharge before admission' AS check_name, count(*) AS rows_failing        -- impossible stay
  FROM encounters WHERE discharge_date < admission_date  -- discharge earlier than admission
UNION ALL SELECT 'encounter never closed (no discharge date)', count(*)            -- open encounter
  FROM encounters WHERE discharge_date IS NULL  -- discharge date empty
UNION ALL SELECT 'admitted before patient was born', count(*)                      -- visit before birth
  FROM encounters e JOIN patients p USING (patient_id) WHERE e.admission_date < p.date_of_birth  -- visit date earlier than date of birth
UNION ALL SELECT 'admitted before patient was registered', count(*)                -- may be legitimate
  FROM encounters e JOIN patients p USING (patient_id) WHERE e.admission_date < p.registered_at  -- visit date earlier than registration
UNION ALL SELECT 'admitted before provider was hired', count(*)                    -- provider not yet employed
  FROM encounters e JOIN providers p USING (provider_id) WHERE e.admission_date < p.hired_at  -- visit date earlier than hire date
UNION ALL SELECT 'diagnosis dated outside its encounter', count(*)                 -- before admit or after discharge
  FROM diagnoses d JOIN encounters e USING (encounter_id)  -- each diagnosis with its visit
  WHERE d.diagnosed_at < e.admission_date OR d.diagnosed_at > e.discharge_date  -- before admission or after discharge
UNION ALL SELECT 'procedure dated outside its encounter', count(*)                 -- same test for procedures
  FROM procedures x JOIN encounters e USING (encounter_id)  -- each procedure with its visit
  WHERE x.performed_at < e.admission_date OR x.performed_at > e.discharge_date  -- before admission or after discharge
UNION ALL SELECT 'bill dated before its encounter', count(*)                       -- billed before the visit
  FROM billing b JOIN encounters e USING (encounter_id) WHERE b.billed_at < e.admission_date  -- bill date earlier than visit date
ORDER BY rows_failing DESC;                                                        -- biggest problem first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/08_date_logic.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/08_date_logic.csv'
