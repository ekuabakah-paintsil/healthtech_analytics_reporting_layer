-- 09_summary_tables.sql: rebuilds the three pre-computed answers from the facts.
-- Each is cleared and refilled inside the load's transaction, so readers never see it empty.

SET search_path TO reporting;  -- everything here is in the reporting schema

DELETE FROM agg_specialty_month;                                 -- Q1: clear, then rebuild
INSERT INTO agg_specialty_month  -- columns in table order
SELECT d.month_start, f.specialty_key, f.visit_type,             -- month, specialty, visit type
       count(*), count(DISTINCT f.patient_key)                   -- visits, different patients
FROM fact_encounter f                                            -- every visit
JOIN dim_date d ON d.date_key = f.admission_date_key             -- its admission month
GROUP BY 1, 2, 3;                                                -- one row per combination

DELETE FROM agg_revenue_month;                                   -- Q4: clear, then rebuild
INSERT INTO agg_revenue_month  -- columns in table order
SELECT d.month_start, b.specialty_key,                           -- billing month, specialty
       count(*), sum(b.charge_amount), sum(b.paid_amount)        -- bills, charged, paid
FROM fact_billing b                                              -- every bill, including possible duplicates
JOIN dim_date d ON d.date_key = b.billed_date_key                -- its billing month
GROUP BY 1, 2;                                                   -- one row per combination

DELETE FROM agg_dx_px_pair;                                      -- Q2: clear, then rebuild
INSERT INTO agg_dx_px_pair  -- columns in table order
SELECT bd.diagnosis_key, bp.procedure_key, count(*)              -- condition, procedure, visits
FROM bridge_encounter_diagnosis bd                               -- each visit's conditions...
JOIN bridge_encounter_procedure bp USING (encounter_id)          -- ...paired with its procedures
GROUP BY 1, 2;                                                   -- one row per pair
