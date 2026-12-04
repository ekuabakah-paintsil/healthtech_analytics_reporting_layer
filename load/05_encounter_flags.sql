-- 05_encounter_flags.sql: works out each visit's flags once, into a temporary table that
-- 06 reads. Same rules as questions q3 (brief's wording) and q3b (standard-style).

SET search_path TO reporting, clinical;  -- write to reporting, read from clinical

CREATE TEMP TABLE encounter_flags ON COMMIT DROP AS                        -- one row per visit
SELECT e.encounter_id,  -- the visit
       r.encounter_id IS NOT NULL AS has_clinical_record,                 -- anything recorded at all?
       (e.visit_type = 'inpatient' AND e.discharge_date >= e.admission_date   -- an inpatient stay
        AND e.discharge_disposition NOT IN ('expired', 'against_advice', 'transferred')  -- ended normally
        AND e.discharge_date <= (SELECT max(admission_date) FROM encounters) - 30)      -- can be followed up
         AS is_index_stay_standard                                        -- judged under standard rules?
FROM encounters e                                                         -- every visit
LEFT JOIN (SELECT encounter_id FROM diagnoses                             -- matched to the visits that
           UNION SELECT encounter_id FROM procedures                      -- have a diagnosis, a procedure
           UNION SELECT encounter_id FROM billing) r USING (encounter_id); -- or a bill (each ID once)
CREATE INDEX ON encounter_flags (encounter_id);                           -- quick lookups in the next steps

CREATE TEMP TABLE readmitted_literal ON COMMIT DROP AS                    -- brief's wording (as q3)
SELECT d.encounter_id FROM encounters d                                   -- a closed visit counts when
WHERE d.discharge_date IS NOT NULL AND EXISTS (SELECT 1 FROM encounters n -- another visit
  WHERE n.patient_id = d.patient_id                                       -- for the same patient
    AND (n.admission_date, n.encounter_id) > (d.admission_date, d.encounter_id)  -- came after it
    AND n.admission_date - d.discharge_date BETWEEN 0 AND 30);            -- 0-30 days after discharge

CREATE TEMP TABLE readmitted_standard ON COMMIT DROP AS                   -- standard-style (as q3b)
SELECT d.encounter_id FROM encounters d                                   -- an index stay counts when
JOIN encounter_flags f USING (encounter_id)  -- with its flags from above
WHERE f.is_index_stay_standard AND d.discharge_disposition <> 'planned_readmission'  -- unplanned
  AND EXISTS (SELECT 1 FROM encounters n                                  -- and another visit
    WHERE n.patient_id = d.patient_id                                     -- for the same patient
      AND n.visit_type IN ('inpatient', 'emergency')                      -- as an admission or ER
      AND n.admission_date - d.discharge_date BETWEEN 1 AND 30);          -- 1-30 days after discharge
