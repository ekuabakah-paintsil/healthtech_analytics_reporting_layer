-- 01_column_catalog.sql: what the database itself declares about every column:
-- data type, whether NULL is allowed, which constraints apply, whether it is indexed.
-- This is the evidence for the schema review (types, keys, missing rules).
-- Output: schema_diagnosis_results/01_column_catalog.csv

-- Stop at the first error instead of carrying on.
\set ON_ERROR_STOP on

SELECT c.table_name,                                                   -- which table
       c.ordinal_position AS position,                                 -- column order in the table
       c.column_name,                                                  -- which column
       CASE WHEN c.data_type = 'numeric'                               -- show precision for money...
            THEN format('numeric(%s,%s)', c.numeric_precision, c.numeric_scale)  -- numeric(precision,scale)
            ELSE c.data_type END AS data_type,                         -- ...otherwise the plain type
       c.is_nullable AS nulls_allowed,                                 -- YES = NULL accepted
       coalesce(k.kinds, 'none') AS constraints,                       -- PRIMARY KEY, FOREIGN KEY, UNIQUE...
       EXISTS (SELECT 1                                                -- is any index on this column?
               FROM pg_index i  -- every index...
               JOIN pg_attribute a ON a.attrelid = i.indrelid          -- the indexed table's columns
               WHERE i.indrelid = format('clinical.%I', c.table_name)::regclass  -- ...on this table
                 AND a.attname = c.column_name                         -- this column...
                 AND a.attnum = ANY (i.indkey)) AS indexed             -- ...is part of the index
FROM information_schema.columns c                                      -- one row per column
LEFT JOIN (SELECT kcu.table_name, kcu.column_name,                     -- constraints per column
                  string_agg(tc.constraint_type, ', ') AS kinds        -- e.g. "PRIMARY KEY"
           FROM information_schema.key_column_usage kcu  -- columns that belong to a constraint
           JOIN information_schema.table_constraints tc                -- what kind of constraint
             USING (constraint_schema, constraint_name)  -- matched by constraint name
           WHERE kcu.table_schema = 'clinical'                         -- only the clinical tables
           GROUP BY kcu.table_name, kcu.column_name) k  -- one row per column
  USING (table_name, column_name)                                      -- attach to the column
WHERE c.table_schema = 'clinical'                                      -- only the clinical tables
ORDER BY c.table_name, c.ordinal_position;                             -- tables in order, columns in order

-- The ; above ran the query and printed it. \g runs it again and saves a CSV (overwritten each run).
\g (format=csv) schema_diagnosis_results/01_column_catalog.csv
-- Confirm on screen where the result went.
\echo 'Saved schema_diagnosis_results/01_column_catalog.csv'
