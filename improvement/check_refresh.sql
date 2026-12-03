-- check_refresh.sql: the morning check. One line: did last night's refresh run, is it
-- recent, and did its totals match the clinical system?
--   docker compose exec db psql -U healthtech -d healthtech -f improvement/check_refresh.sql
-- OK      = refreshed within the last 26 hours and reconciled.
-- STALE   = the last good refresh is older than 26 hours: last night's did not run or failed.
-- NEVER   = no refresh has ever been published.

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Print the whole result without pausing.
\pset pager off

SELECT CASE WHEN r.refresh_id IS NULL THEN 'NEVER'                       -- no refresh yet
            WHEN now() - r.finished_at > interval '26 hours' THEN 'STALE'  -- missed a night
            ELSE 'OK' END AS status,                                     -- recent and reconciled
       to_char(r.finished_at, 'YYYY-MM-DD HH24:MI') AS last_refresh,     -- when the data is from
       round(extract(epoch FROM now() - r.finished_at) / 3600, 1) AS hours_ago,  -- how old it is
       r.seconds AS refresh_seconds,                                     -- how long it took
       r.reporting_visits AS visits,                                     -- visits in the reports
       r.reporting_bills AS bills,                                       -- bills in the reports
       r.reporting_charged AS total_charged,                             -- money in the reports
       r.bills_no_visit, r.possible_duplicates                           -- known problems, still flagged
FROM (SELECT 1) AS one                                                   -- always one row, even if empty
LEFT JOIN LATERAL (SELECT * FROM reporting.refresh_log                   -- the latest refresh
                   ORDER BY refresh_id DESC LIMIT 1) r ON true;
