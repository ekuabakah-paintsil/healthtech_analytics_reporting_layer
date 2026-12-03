-- q1_specialty_volume_by_month.sql
-- Question 1: how busy is each specialty, month by month?
-- Encounter volumes and distinct patients by visit type, per specialty, per month.
-- Answered against the clinical schema as it is.
-- Choices made (record in the findings memo):
--   * Specialty comes from encounters.specialty_id (the value written on the visit),
--     not from the provider. The two disagree on some visits (schema_diagnosis 05).
--   * Month = month of admission_date.
--   * Distinct patients are counted per month; they cannot be added across months.
-- Output: results/questions/q1_specialty_volume_by_month.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long the query takes.
\timing on
-- Print the whole result without pausing.
\pset pager off
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT date_trunc('month', e.admission_date)::date AS month,   -- first day of the admission month
       s.specialty_name,                                        -- specialty written on the visit
       e.visit_type,                                            -- outpatient / inpatient / emergency
       count(*) AS encounters,                                  -- visits in this group
       count(DISTINCT e.patient_id) AS distinct_patients        -- different patients in this group
FROM encounters e                                               -- every visit
JOIN specialties s ON s.specialty_id = e.specialty_id           -- turn the specialty ID into a name
GROUP BY 1, 2, 3                                                -- one row per month, specialty, visit type
ORDER BY 1, 2, 3;                                               -- in date, then name, then type order

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/questions/q1_specialty_volume_by_month.csv
-- Confirm on screen where the result went.
\echo 'Saved results/questions/q1_specialty_volume_by_month.csv'
