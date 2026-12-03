-- 01_small_dimensions.sql: fills dim_date, dim_specialty and dim_department.
-- Upserts: a new row is inserted, an existing one updated, so re-running changes nothing.
-- Key 0 is the "unknown" row in specialty and department.

SET search_path TO reporting, clinical;  -- write to reporting, read from clinical

INSERT INTO dim_date (date_key, month_start, year, month, quarter)        -- one row per day...
SELECT d::date, date_trunc('month', d)::date,                             -- the day, its month
       extract(year FROM d), extract(month FROM d), extract(quarter FROM d)  -- year, month, quarter
FROM generate_series(                                                     -- ...for every day between
       (SELECT least(min(admission_date), min(discharge_date)) FROM encounters),  -- the earliest visit date
       (SELECT greatest(max(admission_date), max(discharge_date),  -- the latest of visit dates...
                        (SELECT max(billed_at) FROM billing)) FROM encounters),   -- and the latest date seen
       interval '1 day') AS d  -- one step per day
ON CONFLICT (date_key) DO NOTHING;                                        -- days already there stay

INSERT INTO dim_specialty (specialty_key, specialty_id, specialty_name)  -- the unknown row
VALUES (0, NULL, '(no matching encounter)')                              -- used by bills with no visit
ON CONFLICT (specialty_key) DO NOTHING;                                   -- add it once

INSERT INTO dim_specialty (specialty_id, specialty_name)                  -- every specialty
SELECT specialty_id, trim(specialty_name) FROM specialties                -- from the clinical schema
ON CONFLICT (specialty_id) DO UPDATE SET specialty_name = EXCLUDED.specialty_name;  -- keep names current

INSERT INTO dim_department (department_key, department_id, department_name, hospital_id, hospital_name)  -- the unknown department row
VALUES (0, NULL, '(not recorded before July 2025)', NULL, 'Unknown')     -- the unknown row
ON CONFLICT (department_key) DO NOTHING;                                  -- add it once

INSERT INTO dim_department (department_id, department_name, hospital_id, hospital_name)  -- every department
SELECT department_id, trim(department_name), hospital_id, trim(hospital_name)            -- hospital copied in
FROM departments                                                          -- from the clinical schema
ON CONFLICT (department_id) DO UPDATE                                     -- already there: refresh it
  SET department_name = EXCLUDED.department_name,                         -- name
      hospital_id     = EXCLUDED.hospital_id,                             -- hospital ID
      hospital_name   = EXCLUDED.hospital_name;                           -- hospital name
