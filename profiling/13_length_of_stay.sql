-- 13_length_of_stay.sql: length of stay by visit type. Outpatient and emergency visits
-- usually end the same day; inpatient stays usually span nights. Shows how well
-- visit_type matches the dates, which matters for the readmission definition.
-- Output: results/profiling/13_length_of_stay.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on
-- Look for the tables in the clinical schema.
SET search_path TO clinical;  -- tables are found in the clinical schema

SELECT visit_type,                                                          -- as written in the data
       count(*) AS encounters,                                              -- visits of this type
       count(*) FILTER (WHERE discharge_date IS NULL) AS not_closed,        -- no discharge date
       count(*) FILTER (WHERE discharge_date = admission_date) AS same_day, -- 0 nights
       count(*) FILTER (WHERE discharge_date > admission_date) AS overnight, -- 1+ nights
       min(discharge_date - admission_date) AS min_days,                    -- shortest stay
       percentile_cont(0.5) WITHIN GROUP  -- the middle value (median)...
         (ORDER BY discharge_date - admission_date) AS median_days,         -- typical stay
       max(discharge_date - admission_date) AS max_days                     -- longest stay
FROM encounters  -- read every encounters row
GROUP BY visit_type                                                         -- one row per spelling
ORDER BY encounters DESC;                                                   -- most common first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) results/profiling/13_length_of_stay.csv
-- Confirm on screen where the result went.
\echo 'Saved results/profiling/13_length_of_stay.csv'
