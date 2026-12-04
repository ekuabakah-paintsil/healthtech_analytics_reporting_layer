-- 17_city_vs_region.sql: is each patient's city in the region recorded for them?
-- Compares against the region each city actually lies in. A mismatch shows the two
-- fields disagree; it cannot say which of the two is wrong.
-- Output: results/profiling/17_city_vs_region.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

WITH city_region(city, region) AS (VALUES                    -- where each city really is
  ('accra', 'Greater Accra'), ('tema', 'Greater Accra'),  -- Greater Accra cities
  ('kumasi', 'Ashanti'), ('cape coast', 'Central'),  -- Ashanti and Central
  ('takoradi', 'Western'), ('ho', 'Volta'), ('tamale', 'Northern'))  -- Western, Volta, Northern
SELECT p.city,                                               -- city as recorded
       coalesce(c.region, 'city not in list') AS correct_region,  -- where it should be
       count(*) AS patients,                                 -- patients in this city
       count(*) FILTER (WHERE p.region = c.region) AS region_matches,    -- region agrees
       count(*) FILTER (WHERE p.region <> c.region) AS region_differs,   -- region disagrees
       round(100.0 * count(*) FILTER (WHERE p.region <> c.region)  -- disagreeing patients as a share...
             / count(*), 1) AS differs_pct,                  -- share that disagrees
       count(DISTINCT p.region) AS regions_recorded          -- how many regions this city appears in
FROM patients p  -- read every patient
LEFT JOIN city_region c ON c.city = lower(trim(p.city))      -- match ignoring case and spaces
GROUP BY p.city, c.region                                    -- one row per city
ORDER BY differs_pct DESC NULLS FIRST;                       -- worst city first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/17_city_vs_region.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/17_city_vs_region.csv'
