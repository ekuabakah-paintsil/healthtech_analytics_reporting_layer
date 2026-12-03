-- q4_revenue_by_specialty_by_month.sql
-- Question 4: where does the money come from?
-- Revenue by specialty by month, from billing. Answered against the clinical schema as it is.
-- Choices made (record in the findings memo):
--   * Billing has no specialty, so each bill takes the specialty of its encounter.
--   * Bills whose encounter does not exist are kept under "(no matching encounter)"
--     instead of silently disappearing from the total.
--   * Every bill is summed, including visits with two bills: the schema cannot tell an
--     extra bill from a duplicate.
--   * Month = month of billed_at. Both charged and paid amounts are shown.
-- Output: results/questions/q4_revenue_by_specialty_by_month.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long the query takes.
\timing on
-- Print the whole result without pausing.
\pset pager off
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT date_trunc('month', b.billed_at)::date AS month,                -- first day of the billing month
       coalesce(s.specialty_name, '(no matching encounter)') AS specialty,  -- where the bill belongs
       count(*) AS bills,                                               -- bills in this group
       sum(b.charge_amount) AS charged,                                 -- amount billed
       sum(b.paid_amount) AS paid,                                      -- amount actually received
       round(100.0 * sum(b.paid_amount)  -- paid as a share...
             / nullif(sum(b.charge_amount), 0), 1) AS paid_pct          -- share of charges collected
FROM billing b                                                          -- every bill
LEFT JOIN encounters e ON e.encounter_id = b.encounter_id               -- its visit, if it exists
LEFT JOIN specialties s ON s.specialty_id = e.specialty_id              -- that visit's specialty name
GROUP BY 1, 2                                                           -- one row per month and specialty
ORDER BY 1, 2;                                                          -- in date, then name order

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/questions/q4_revenue_by_specialty_by_month.csv
-- Confirm on screen where the result went.
\echo 'Saved results/questions/q4_revenue_by_specialty_by_month.csv'
