-- 03_orphan_references.sql: the schema declares no foreign keys, so test every
-- implied relationship. An orphan is a non-NULL reference that matches no parent row.
-- Output: results/profiling/03_orphan_references.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT 'encounters.patient_id -> patients' AS relationship, count(*) AS orphan_rows   -- visit for an unknown patient
  FROM encounters c WHERE NOT EXISTS (SELECT 1 FROM patients p WHERE p.patient_id = c.patient_id) AND c.patient_id IS NOT NULL  -- encounters rows whose reference matches no patients row
UNION ALL SELECT 'encounters.provider_id -> providers', count(*)                       -- visit by an unknown provider
  FROM encounters c WHERE NOT EXISTS (SELECT 1 FROM providers p WHERE p.provider_id = c.provider_id) AND c.provider_id IS NOT NULL  -- encounters rows whose reference matches no providers row
UNION ALL SELECT 'encounters.department_id -> departments', count(*)                   -- visit in an unknown department
  FROM encounters c WHERE NOT EXISTS (SELECT 1 FROM departments d WHERE d.department_id = c.department_id) AND c.department_id IS NOT NULL  -- encounters rows whose reference matches no departments row
UNION ALL SELECT 'encounters.specialty_id -> specialties', count(*)                    -- visit with an unknown specialty
  FROM encounters c WHERE NOT EXISTS (SELECT 1 FROM specialties s WHERE s.specialty_id = c.specialty_id) AND c.specialty_id IS NOT NULL  -- encounters rows whose reference matches no specialties row
UNION ALL SELECT 'diagnoses.encounter_id -> encounters', count(*)                      -- diagnosis for an unknown visit
  FROM diagnoses c WHERE NOT EXISTS (SELECT 1 FROM encounters e WHERE e.encounter_id = c.encounter_id) AND c.encounter_id IS NOT NULL  -- diagnoses rows whose reference matches no encounters row
UNION ALL SELECT 'procedures.encounter_id -> encounters', count(*)                     -- procedure for an unknown visit
  FROM procedures c WHERE NOT EXISTS (SELECT 1 FROM encounters e WHERE e.encounter_id = c.encounter_id) AND c.encounter_id IS NOT NULL  -- procedures rows whose reference matches no encounters row
UNION ALL SELECT 'procedures.provider_id -> providers', count(*)                       -- procedure by an unknown provider
  FROM procedures c WHERE NOT EXISTS (SELECT 1 FROM providers p WHERE p.provider_id = c.provider_id) AND c.provider_id IS NOT NULL  -- procedures rows whose reference matches no providers row
UNION ALL SELECT 'billing.encounter_id -> encounters', count(*)                        -- bill for an unknown visit
  FROM billing c WHERE NOT EXISTS (SELECT 1 FROM encounters e WHERE e.encounter_id = c.encounter_id) AND c.encounter_id IS NOT NULL  -- billing rows whose reference matches no encounters row
UNION ALL SELECT 'providers.department_id -> departments', count(*)                    -- provider in an unknown department
  FROM providers c WHERE NOT EXISTS (SELECT 1 FROM departments d WHERE d.department_id = c.department_id) AND c.department_id IS NOT NULL  -- providers rows whose reference matches no departments row
UNION ALL SELECT 'providers.specialty_id -> specialties', count(*)                     -- provider with an unknown specialty
  FROM providers c WHERE NOT EXISTS (SELECT 1 FROM specialties s WHERE s.specialty_id = c.specialty_id) AND c.specialty_id IS NOT NULL  -- providers rows whose reference matches no specialties row
ORDER BY orphan_rows DESC;                                                             -- worst relationship first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/03_orphan_references.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/03_orphan_references.csv'
