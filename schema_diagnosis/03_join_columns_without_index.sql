-- 03_join_columns_without_index.sql: every column the four questions join on, and
-- whether an index exists for it. A join column with no index forces PostgreSQL to
-- read the whole table, which is the main reason reports on this schema are slow.
-- Output: schema_diagnosis_results/03_join_columns_without_index.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on

WITH join_cols(tbl, col, points_to) AS (VALUES                     -- implied relationships
  ('encounters', 'patient_id',    'patients'),                     -- visit -> patient
  ('encounters', 'provider_id',   'providers'),                    -- visit -> provider
  ('encounters', 'department_id', 'departments'),                  -- visit -> department
  ('encounters', 'specialty_id',  'specialties'),                  -- visit -> specialty
  ('diagnoses',  'encounter_id',  'encounters'),                   -- diagnosis -> visit
  ('procedures', 'encounter_id',  'encounters'),                   -- procedure -> visit
  ('procedures', 'provider_id',   'providers'),                    -- procedure -> provider
  ('billing',    'encounter_id',  'encounters'),                   -- bill -> visit
  ('providers',  'department_id', 'departments'),                  -- provider -> department
  ('providers',  'specialty_id',  'specialties'))                  -- provider -> specialty
SELECT j.tbl || '.' || j.col AS join_column,                       -- e.g. diagnoses.encounter_id
       j.points_to,                                                -- the table it refers to
       EXISTS (SELECT 1 FROM pg_index i                            -- is there an index...
               JOIN pg_attribute a ON a.attrelid = i.indrelid      -- ...whose columns...
               WHERE i.indrelid = format('clinical.%I', j.tbl)::regclass  -- ...on this table...
                 AND a.attname = j.col                             -- ...include this column...
                 AND a.attnum = i.indkey[0]) AS has_index,         -- ...as its first column?
       EXISTS (SELECT 1 FROM pg_constraint k                       -- is there a foreign key...
               WHERE k.conrelid = format('clinical.%I', j.tbl)::regclass  -- ...on this table...
                 AND k.contype = 'f') AS has_foreign_key,          -- ...of any kind?
       (SELECT reltuples::bigint FROM pg_class                     -- rows read when no index helps
         WHERE oid = format('clinical.%I', j.tbl)::regclass) AS rows_scanned_without_index  -- ...from the planner statistics
FROM join_cols j                                                   -- one result row per join column
ORDER BY rows_scanned_without_index DESC;                          -- costliest scans first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) schema_diagnosis_results/03_join_columns_without_index.csv
-- Confirm on screen where the result went.
\echo 'Saved schema_diagnosis_results/03_join_columns_without_index.csv'
