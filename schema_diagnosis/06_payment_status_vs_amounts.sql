-- 06_payment_status_vs_amounts.sql: payment_status can be worked out from the
-- amounts, so storing both lets them disagree. Cross-tabulates each status against
-- what the amounts actually say.
-- Output: schema_diagnosis_results/06_payment_status_vs_amounts.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT payment_status,                                                     -- status as recorded
       count(*) AS bills,                                                  -- bills with this status
       count(*) FILTER (WHERE paid_amount = 0) AS nothing_paid,            -- amounts say: unpaid
       count(*) FILTER (WHERE paid_amount > 0  -- something paid...
                          AND paid_amount < charge_amount) AS part_paid,   -- amounts say: partly paid
       count(*) FILTER (WHERE paid_amount = charge_amount) AS fully_paid,  -- amounts say: paid in full
       count(*) FILTER (WHERE paid_amount > charge_amount) AS overpaid,    -- amounts say: paid too much
       count(*) FILTER (WHERE paid_amount IS NULL  -- an amount is missing...
                           OR charge_amount IS NULL) AS amount_missing     -- cannot tell
FROM billing                                                               -- read every bill
GROUP BY payment_status                                                    -- one row per status
ORDER BY bills DESC;                                                       -- most common first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) schema_diagnosis_results/06_payment_status_vs_amounts.csv
-- Confirm on screen where the result went.
\echo 'Saved schema_diagnosis_results/06_payment_status_vs_amounts.csv'
