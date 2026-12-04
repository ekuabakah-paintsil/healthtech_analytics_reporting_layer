-- 10_refresh_log.sql: last step of the refresh. Compares the reporting layer's totals with
-- the clinical schema's and records the result. If any total differs, the refresh is
-- stopped and rolled back, so yesterday's correct numbers stay in place. A passing refresh
-- stores its deltas (all zero) in refresh_log; a failing one prints them in the error, since
-- the rollback also removes its log row.

SET search_path TO reporting, clinical;  -- write to reporting, read from clinical

INSERT INTO refresh_log (started_at, finished_at, seconds, clinical_visits, reporting_visits,
                         clinical_bills, reporting_bills, clinical_charged, reporting_charged,
                         bills_no_visit, possible_duplicates, checks_passed)  -- the columns filled
SELECT now(), clock_timestamp(),                               -- now() = when the transaction began
       round(extract(epoch FROM clock_timestamp() - now())::numeric, 1),  -- seconds taken so far
       cv, rv, cb, rb, cc, rc, nv, pd,                         -- the totals worked out below
       cv = rv AND cb = rb AND cc = rc                         -- passed only if all three match
FROM (SELECT (SELECT count(*) FROM encounters) AS cv,          -- visits, clinical
             (SELECT count(*) FROM fact_encounter) AS rv,      -- visits, reporting
             (SELECT count(*) FROM billing) AS cb,             -- bills, clinical
             (SELECT count(*) FROM fact_billing) AS rb,        -- bills, reporting
             (SELECT coalesce(sum(charge_amount), 0) FROM billing) AS cc,      -- charged, clinical
             (SELECT coalesce(sum(charged), 0) FROM agg_revenue_month) AS rc,  -- charged, Q4 summary
             (SELECT count(*) FROM fact_billing WHERE NOT has_encounter) AS nv,    -- orphan bills
             (SELECT count(*) FROM fact_billing WHERE possible_duplicate) AS pd    -- flagged repeats
     ) AS totals;

DO $$                                                          -- refuse to publish a mismatch
DECLARE r refresh_log;                                         -- this refresh's row
BEGIN                                                          -- start of the check
  SELECT * INTO r FROM refresh_log ORDER BY refresh_id DESC LIMIT 1;  -- the row just written
  IF NOT r.checks_passed THEN                                  -- any delta is not zero
    RAISE EXCEPTION 'Reconciliation failed (visits %, bills %, charged %). Refresh rolled back.',
      r.visits_delta, r.bills_delta, r.charged_delta;          -- the size of the gap, in the message,
  END IF;                                                      -- because the rollback removes this row
END $$;                                                        -- matched: carry on to COMMIT
