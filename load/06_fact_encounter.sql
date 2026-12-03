-- 06_fact_encounter.sql: reloads fact_encounter, one row per visit. Delete-and-reload inside
-- the load's single transaction (topic 11.2): readers see the old rows until the commit,
-- and running the load twice gives the same rows.

SET search_path TO reporting, clinical;  -- write to reporting, read from clinical

DELETE FROM bridge_encounter_diagnosis;                       -- bridges point at the fact: clear them first
DELETE FROM bridge_encounter_procedure;                       -- (reloaded in 07)
DELETE FROM fact_encounter;                                   -- clear the fact table

INSERT INTO fact_encounter  -- columns in table order
SELECT e.encounter_id,                                        -- visit ID
       dp.patient_key,                                        -- patient (real or inferred row)
       pv.provider_key,                                       -- provider version valid on the admission date
       ds.specialty_key,                                      -- specialty written on the visit
       coalesce(dd.department_key, 0),                        -- department, or 0 = not recorded
       e.admission_date, e.discharge_date,                    -- date keys
       e.visit_type, e.admission_source, e.discharge_disposition,  -- as recorded
       e.discharge_date - e.admission_date,                   -- length of stay in days
       e.discharge_date IS NOT NULL,                          -- is_closed
       f.has_clinical_record,                                 -- anything recorded?
       rl.encounter_id IS NOT NULL,                           -- readmitted, brief's wording
       f.is_index_stay_standard IS TRUE,                      -- judged under standard rules
       rs.encounter_id IS NOT NULL                            -- readmitted, standard rules
FROM encounters e                                             -- every visit
JOIN encounter_flags f USING (encounter_id)                   -- its flags (from 05)
JOIN dim_patient dp ON dp.patient_id = e.patient_id           -- its patient key
JOIN dim_provider pv ON pv.provider_id = e.provider_id        -- its provider key...
                    AND e.admission_date BETWEEN pv.valid_from AND pv.valid_to  -- ...for that date
JOIN dim_specialty ds ON ds.specialty_id = e.specialty_id     -- its specialty key
LEFT JOIN dim_department dd ON dd.department_id = e.department_id  -- its department key, if any
LEFT JOIN readmitted_literal rl USING (encounter_id)          -- marked if readmitted (brief's wording)
LEFT JOIN readmitted_standard rs USING (encounter_id);        -- marked if readmitted (standard rules)
