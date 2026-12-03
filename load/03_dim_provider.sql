-- 03_dim_provider.sql: Type 2 load of dim_provider (topic 7.1). When a provider's department
-- changes, the current row is closed and a new version opened, in the same transaction.
-- A provider's first version starts on 1900-01-01, so it covers every visit before tracking began.

SET search_path TO reporting, clinical;  -- write to reporting, read from clinical

CREATE TEMP TABLE staging_provider ON COMMIT DROP AS                      -- today's providers, with names
SELECT p.provider_id, trim(p.full_name) AS full_name, p.npi, s.specialty_name,  -- ID, name, NPI, specialty...
       p.department_id, d.department_name, d.hospital_name, p.active, p.hired_at  -- ...department, hospital, status, hire date
FROM providers p                                                          -- every provider...
LEFT JOIN specialties s ON s.specialty_id = p.specialty_id                -- ...with their specialty name
LEFT JOIN departments d ON d.department_id = p.department_id;             -- ...and department and hospital

UPDATE dim_provider v                                                     -- 0. a version opened today that
SET department_id = s.department_id, department_name = s.department_name, -- changes again today is corrected
    hospital_name = s.hospital_name                                       -- in place: a one-day version
FROM staging_provider s                                                   -- would end before it starts
WHERE v.provider_id = s.provider_id AND v.is_current AND v.valid_from = current_date  -- current, opened today...
  AND v.department_id IS DISTINCT FROM s.department_id;                   -- only if the department differs

UPDATE dim_provider v                                                     -- 1. close the current version...
SET valid_to = current_date - 1, is_current = false                       -- ...ending yesterday
FROM staging_provider s  -- compare with today's providers
WHERE v.provider_id = s.provider_id AND v.is_current                      -- ...of each provider...
  AND v.department_id IS DISTINCT FROM s.department_id;                   -- ...whose department changed

INSERT INTO dim_provider (provider_id, full_name, npi, specialty_name, department_id,  -- columns being filled...
                          department_name, hospital_name, active, hired_at, valid_from, is_current)  -- ...for the new version
SELECT s.provider_id, s.full_name, s.npi, s.specialty_name, s.department_id,  -- 2. open a new version
       s.department_name, s.hospital_name, s.active, s.hired_at,  -- details copied from staging
       CASE WHEN EXISTS (SELECT 1 FROM dim_provider o WHERE o.provider_id = s.provider_id)  -- seen before (closed today)?
            THEN current_date ELSE DATE '1900-01-01' END,                 -- from today, or from the start
       true                                                               -- it is the current version
FROM staging_provider s  -- from today's providers
WHERE NOT EXISTS (SELECT 1 FROM dim_provider v                            -- for providers with no
                  WHERE v.provider_id = s.provider_id AND v.is_current);  -- current version: new or closed

UPDATE dim_provider v                                                     -- 3. other details are not history:
SET full_name = s.full_name, npi = s.npi, active = s.active               -- correct them on the current row
FROM staging_provider s  -- compare with today's providers
WHERE v.provider_id = s.provider_id AND v.is_current  -- the current version only...
  AND (v.full_name, v.npi, v.active) IS DISTINCT FROM (s.full_name, s.npi, s.active);  -- only if changed

INSERT INTO dim_provider (provider_id, valid_from, is_current, is_inferred)  -- 4. inferred rows for
SELECT DISTINCT e.provider_id, DATE '1900-01-01', true, true               -- provider IDs on visits
FROM encounters e  -- from every visit
WHERE NOT EXISTS (SELECT 1 FROM providers p WHERE p.provider_id = e.provider_id)  -- with no provider record
ON CONFLICT DO NOTHING;                                                    -- already there: leave it
