-- 16_sex_vs_first_name.sql: does the recorded sex fit the first name? Uses a small
-- list of each name's conventional sex (Akan day names, common English names).
-- A mismatch shows the two fields disagree; it cannot say which field is wrong,
-- and names like Nana and Selorm are used for both sexes.
-- Output: results/profiling/16_sex_vs_first_name.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

WITH name_sex(first_name, usual) AS (VALUES                        -- conventional sex per name
  ('kofi','M'),('kojo','M'),('kwaku','M'),('kwame','M'),('kwesi','M'),('yaw','M'),('fiifi','M'),  -- Akan male day names
  ('daniel','M'),('emmanuel','M'),('samuel','M'),('ibrahim','M'),  -- common male English/Arabic names
  ('abena','F'),('adjoa','F'),('adwoa','F'),('akosua','F'),('akua','F'),('ama','F'),('efua','F'),  -- Akan female day names
  ('esi','F'),('yaa','F'),('naa','F'),('comfort','F'),('grace','F'),('patience','F'),('rita','F'),  -- more female names
  ('zuwera','F'),('nana','either'),('selorm','either')),  -- unisex names: never a mismatch
p AS (                                                             -- each patient, sex standardised
  SELECT lower(trim(first_name)) AS name,                          -- name ignoring case and spaces
         CASE WHEN upper(trim(sex)) IN ('M','MALE','1') THEN 'M'   -- same rules as file 15
              WHEN upper(trim(sex)) IN ('F','FEMALE','2') THEN 'F'  -- female codes
              ELSE 'unknown' END AS sex                            -- U, NULL or anything else
  FROM patients)  -- read every patient
SELECT p.name AS first_name,                                       -- name (lowercased)
       coalesce(n.usual, 'not in list') AS usual_sex,              -- what the name suggests
       count(*) AS patients,                                       -- patients with this name
       count(*) FILTER (WHERE p.sex = 'M') AS recorded_m,          -- recorded male
       count(*) FILTER (WHERE p.sex = 'F') AS recorded_f,          -- recorded female
       count(*) FILTER (WHERE p.sex = 'unknown') AS recorded_unknown,  -- U, NULL or other
       count(*) FILTER (WHERE n.usual IN ('M','F') AND p.sex IN ('M','F')  -- name has a usual sex, sex is known...
                          AND p.sex <> n.usual) AS mismatched      -- known sex that contradicts name
FROM p LEFT JOIN name_sex n ON n.first_name = p.name               -- keep names not in the list
GROUP BY p.name, n.usual                                           -- one row per name
ORDER BY usual_sex, first_name;                                    -- male names, then female, etc.

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/16_sex_vs_first_name.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/16_sex_vs_first_name.csv'
