-- 02_dim_patient.sql: fills dim_patient. Names are trimmed and given consistent casing,
-- and the ten sex codes are mapped to M / F / U (1 = M and 2 = F is an assumption: F-13).
-- Patient IDs used on visits but missing from the patient table get an inferred row.

SET search_path TO reporting, clinical;  -- write to reporting, read from clinical

INSERT INTO dim_patient (patient_id, first_name, last_name, date_of_birth, sex,  -- columns being filled...
                         city, region, registered_at, is_inferred)        -- every patient...
SELECT patient_id,  -- the patient ID
       initcap(trim(first_name)), initcap(trim(last_name)),               -- "KOFI " becomes "Kofi"
       date_of_birth,                                                      -- as recorded
       CASE WHEN upper(trim(sex)) IN ('M', 'MALE', '1') THEN 'M'           -- male codes
            WHEN upper(trim(sex)) IN ('F', 'FEMALE', '2') THEN 'F'         -- female codes
            ELSE 'U' END,                                                  -- U, empty or anything else
       trim(city), trim(region), registered_at,                            -- as recorded
       false                                                               -- a real patient record
FROM patients                                                              -- ...from the clinical schema
ON CONFLICT (patient_id) DO UPDATE                                         -- already there: refresh it
  SET first_name = EXCLUDED.first_name, last_name = EXCLUDED.last_name,    -- names
      date_of_birth = EXCLUDED.date_of_birth, sex = EXCLUDED.sex,          -- birth date and sex
      city = EXCLUDED.city, region = EXCLUDED.region,                      -- location
      registered_at = EXCLUDED.registered_at,                              -- registration date
      is_inferred = false;                                                 -- a record now exists

INSERT INTO dim_patient (patient_id, sex, is_inferred)                     -- inferred rows...
SELECT DISTINCT e.patient_id, 'U', true                                    -- ID only, sex unknown
FROM encounters e                                                          -- ...for IDs on visits...
WHERE NOT EXISTS (SELECT 1 FROM patients p WHERE p.patient_id = e.patient_id)  -- ...with no patient record
ON CONFLICT (patient_id) DO NOTHING;                                       -- already there: leave it
