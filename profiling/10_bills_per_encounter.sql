-- 10_bills_per_encounter.sql: "one encounter does not always mean one bill".
-- Part A: how many encounters have 0, 1, 2, 3+ bills. Part B: amounts that look wrong.
-- Output: results/profiling/10a_bills_per_encounter.csv, results/profiling/10b_billing_amounts.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

-- Part A: bills per encounter, starting from encounters so zero-bill visits are counted.
SELECT CASE WHEN n >= 3 THEN '3+' ELSE n::text END AS bills_per_encounter,   -- bucket label
       count(*) AS encounters                                                -- visits in the bucket
FROM (SELECT e.encounter_id, count(b.billing_id) AS n                       -- bills for each visit
      FROM encounters e LEFT JOIN billing b USING (encounter_id)            -- keep visits with no bill
      GROUP BY e.encounter_id) AS per_visit  -- one row per visit
GROUP BY 1                                                                   -- one row per bucket
ORDER BY 1;                                                                  -- 0, 1, 2, 3+
-- Run it again and save the result as a CSV (overwritten each run).
\g (format=csv) results/profiling/10a_bills_per_encounter.csv

-- Part B: amount checks.
SELECT 'charge missing' AS check_name, count(*) AS rows_failing FROM billing WHERE charge_amount IS NULL  -- bill with no amount
UNION ALL SELECT 'charge zero or negative', count(*) FROM billing WHERE charge_amount <= 0  -- zero or credit amount
UNION ALL SELECT 'paid more than charged', count(*) FROM billing WHERE paid_amount > charge_amount  -- more paid than billed
UNION ALL SELECT 'paid amount negative', count(*) FROM billing WHERE paid_amount < 0  -- refund or sign error
UNION ALL SELECT 'status paid but nothing paid', count(*)                    -- status and amount disagree
  FROM billing WHERE payment_status = 'paid' AND coalesce(paid_amount, 0) = 0  -- status says paid, amount says nothing
ORDER BY rows_failing DESC;                                                  -- biggest problem first
-- Run it again and save the result as a CSV (overwritten each run).
\g (format=csv) results/profiling/10b_billing_amounts.csv

-- Confirm on screen where the results went.
\echo 'Saved results/profiling/10a_bills_per_encounter.csv and results/profiling/10b_billing_amounts.csv'
