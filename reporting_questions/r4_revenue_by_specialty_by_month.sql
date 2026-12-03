-- r4_revenue_by_specialty_by_month.sql
-- Question 4 against the REPORTING LAYER: bills, charged and paid per billing month and
-- specialty. Reads the pre-computed summary table. Bills with no visit appear under
-- "(no matching encounter)", as in q4. Same answer as q4.
-- Output: results/reporting_questions/r4_revenue_by_specialty_by_month.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long the query takes.
\timing on
-- Print the whole result without pausing.
\pset pager off

SELECT a.month_start AS month,                                -- first day of the billing month
       s.specialty_name AS specialty,                         -- where the bill belongs
       a.bills,                                               -- bills in this group
       a.charged,                                             -- amount billed
       a.paid,                                                -- amount actually received
       round(100.0 * a.paid / nullif(a.charged, 0), 1) AS paid_pct  -- share of charges collected
FROM reporting.agg_revenue_month a                            -- pre-computed by the load
JOIN reporting.dim_specialty s USING (specialty_key)          -- turn the key into a name
ORDER BY 1, 2;                                                -- in date, then name order

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/reporting_questions/r4_revenue_by_specialty_by_month.csv
-- Confirm on screen where the result went.
\echo 'Saved results/reporting_questions/r4_revenue_by_specialty_by_month.csv'
