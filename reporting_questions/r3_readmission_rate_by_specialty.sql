-- r3_readmission_rate_by_specialty.sql
-- Question 3 (brief's wording) against the REPORTING LAYER. The expensive part, finding
-- whether each patient came back within 30 days, was done once by the load and stored as
-- readmitted_literal on every visit. Here we only count flags. Same answer as q3.
-- Discharge = every visit with a discharge date (is_closed), of any type, same-day visits
-- included. That is deliberate: it is the brief's wording read literally ("a discharge followed
-- by a new encounter for the same patient within 30 days"), exactly as in q3. The holes it
-- leaves (outpatient visits, deaths, planned returns) are F-02 in data_findings.md; r3b
-- answers the same question with them excluded.
-- Output: results/reporting_questions/r3_readmission_rate_by_specialty.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Show how long the query takes.
\timing on
-- Print the whole result without pausing.
\pset pager off

SELECT coalesce(s.specialty_name, 'ALL SPECIALTIES') AS specialty,          -- name, or the network total
       count(*) AS discharges,                                              -- closed visits
       count(*) FILTER (WHERE f.readmitted_literal) AS readmissions,        -- flagged by the load
       round(100.0 * count(*) FILTER (WHERE f.readmitted_literal)
             / count(*), 2) AS readmission_rate_pct                         -- as % of discharges
FROM reporting.fact_encounter f                                             -- every visit
JOIN reporting.dim_specialty s USING (specialty_key)                        -- with its specialty name
WHERE f.is_closed                                                           -- only visits that ended
GROUP BY ROLLUP (s.specialty_name)                                          -- per specialty, plus a total
ORDER BY (s.specialty_name IS NULL), readmission_rate_pct DESC;             -- specialties first, total last

\g (format=csv) results/reporting_questions/r3_readmission_rate_by_specialty.csv
-- Confirm on screen where the result went.
\echo 'Saved results/reporting_questions/r3_readmission_rate_by_specialty.csv'
