-- 02_constraint_summary.sql: per table, how many rules the database enforces.
-- Counts columns, columns that accept NULL, primary keys, foreign keys, unique
-- constraints, CHECK constraints and indexes, plus the table's size on disk.
-- Output: schema_diagnosis_results/02_constraint_summary.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on

SELECT cl.relname AS table_name,                                     -- which table
       (SELECT count(*) FROM pg_attribute a                          -- its columns...
         WHERE a.attrelid = cl.oid AND a.attnum > 0 AND NOT a.attisdropped) AS columns,  -- ...still in use
       (SELECT count(*) FROM pg_attribute a                          -- columns that accept NULL
         WHERE a.attrelid = cl.oid AND a.attnum > 0 AND NOT a.attisdropped AND NOT a.attnotnull) AS nullable_columns,  -- ...that are not NOT NULL
       (SELECT count(*) FROM pg_constraint k WHERE k.conrelid = cl.oid AND k.contype = 'p') AS primary_keys,  -- p = primary key
       (SELECT count(*) FROM pg_constraint k WHERE k.conrelid = cl.oid AND k.contype = 'f') AS foreign_keys,  -- f = foreign key
       (SELECT count(*) FROM pg_constraint k WHERE k.conrelid = cl.oid AND k.contype = 'u') AS unique_constraints,  -- u = unique
       (SELECT count(*) FROM pg_constraint k WHERE k.conrelid = cl.oid AND k.contype = 'c') AS check_constraints,  -- c = CHECK rule
       (SELECT count(*) FROM pg_index i WHERE i.indrelid = cl.oid) AS indexes,               -- indexes of any kind
       cl.reltuples::bigint AS estimated_rows,                       -- row estimate from the last ANALYZE
       pg_size_pretty(pg_total_relation_size(cl.oid)) AS size_on_disk  -- table + its indexes
FROM pg_class cl                                                     -- every table-like object...
JOIN pg_namespace n ON n.oid = cl.relnamespace                       -- ...with its schema
WHERE n.nspname = 'clinical'                                         -- only the clinical schema
  AND cl.relkind = 'r'                                               -- only ordinary tables
ORDER BY pg_total_relation_size(cl.oid) DESC;                        -- biggest table first

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) schema_diagnosis_results/02_constraint_summary.csv
-- Confirm on screen where the result went.
\echo 'Saved schema_diagnosis_results/02_constraint_summary.csv'
