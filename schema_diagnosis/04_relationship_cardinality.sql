-- 04_relationship_cardinality.sql: for each one-to-many relationship, how many
-- children each parent really has. "Parents with none" decides zero-or-many vs
-- one-or-many on the ERD's crow's feet; the maximum shows how far a join can fan out.
-- Output: schema_diagnosis_results/04_relationship_cardinality.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT 'patients 1 -< encounters' AS relationship, count(*) AS parents,          -- every patient...
       count(*) FILTER (WHERE n = 0) AS parents_with_none, min(n) AS min_children, -- ...and their visits
       round(avg(n), 2) AS avg_children, max(n) AS max_children  -- average and maximum per parent
FROM (SELECT p.patient_id, count(e.encounter_id) AS n FROM patients p LEFT JOIN encounters e USING (patient_id) GROUP BY 1) x  -- children counted per patient, zero kept
UNION ALL SELECT 'providers 1 -< encounters', count(*), count(*) FILTER (WHERE n = 0), min(n), round(avg(n), 2), max(n)  -- visits per provider
FROM (SELECT p.provider_id, count(e.encounter_id) AS n FROM providers p LEFT JOIN encounters e USING (provider_id) GROUP BY 1) x  -- children counted per provider
UNION ALL SELECT 'encounters 1 -< diagnoses', count(*), count(*) FILTER (WHERE n = 0), min(n), round(avg(n), 2), max(n)  -- diagnoses per visit
FROM (SELECT e.encounter_id, count(d.diagnosis_id) AS n FROM encounters e LEFT JOIN diagnoses d USING (encounter_id) GROUP BY 1) x  -- children counted per visit
UNION ALL SELECT 'encounters 1 -< procedures', count(*), count(*) FILTER (WHERE n = 0), min(n), round(avg(n), 2), max(n) -- procedures per visit
FROM (SELECT e.encounter_id, count(r.procedure_id) AS n FROM encounters e LEFT JOIN procedures r USING (encounter_id) GROUP BY 1) x  -- children counted per visit
UNION ALL SELECT 'encounters 1 -< billing', count(*), count(*) FILTER (WHERE n = 0), min(n), round(avg(n), 2), max(n)    -- bills per visit
FROM (SELECT e.encounter_id, count(b.billing_id) AS n FROM encounters e LEFT JOIN billing b USING (encounter_id) GROUP BY 1) x  -- children counted per visit
UNION ALL SELECT 'departments 1 -< providers', count(*), count(*) FILTER (WHERE n = 0), min(n), round(avg(n), 2), max(n) -- providers per department
FROM (SELECT d.department_id, count(p.provider_id) AS n FROM departments d LEFT JOIN providers p USING (department_id) GROUP BY 1) x  -- children counted per department
UNION ALL SELECT 'specialties 1 -< providers', count(*), count(*) FILTER (WHERE n = 0), min(n), round(avg(n), 2), max(n) -- providers per specialty
FROM (SELECT s.specialty_id, count(p.provider_id) AS n FROM specialties s LEFT JOIN providers p USING (specialty_id) GROUP BY 1) x  -- children counted per specialty
UNION ALL SELECT 'encounter: diagnoses x procedures', count(*), count(*) FILTER (WHERE n = 0), min(n), round(avg(n), 2), max(n) -- rows a dx-px join makes per visit
FROM (SELECT e.encounter_id, coalesce(d.k, 0) * coalesce(r.k, 0) AS n          -- diagnoses times procedures
      FROM encounters e                                                          -- every visit...
      LEFT JOIN (SELECT encounter_id, count(*) AS k FROM diagnoses GROUP BY 1) d USING (encounter_id)   -- ...its diagnosis count
      LEFT JOIN (SELECT encounter_id, count(*) AS k FROM procedures GROUP BY 1) r USING (encounter_id)  -- ...its procedure count
     ) x;                                                                        -- the double-count multiplier

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) schema_diagnosis_results/04_relationship_cardinality.csv
-- Confirm on screen where the result went.
\echo 'Saved schema_diagnosis_results/04_relationship_cardinality.csv'
