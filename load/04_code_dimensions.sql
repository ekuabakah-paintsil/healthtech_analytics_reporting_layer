-- 04_code_dimensions.sql: fills dim_diagnosis and dim_procedure, one row per code.
-- Diagnosis codes are tidied to the standard form: spaces and dots removed, letters
-- upper-cased, then the dot put back after the third character (I509 -> I50.9).
-- Each code has exactly one description in today's extract (checked below). If the clinical
-- system ever gives a code two descriptions, min() keeps the alphabetically first one so the
-- result is repeatable, and the check prints a warning naming how many codes are affected.

SET search_path TO reporting, clinical;  -- write to reporting, read from clinical

INSERT INTO dim_diagnosis (icd10_code, icd10_description)                 -- one row per condition
SELECT CASE WHEN length(c) > 3 THEN left(c, 3) || '.' || substr(c, 4)     -- codes longer than 3 get the dot back
            ELSE c END,                                                    -- 3-character codes (I10) have no dot
       min(icd10_description)                                              -- the one description (see header)
FROM (SELECT upper(replace(trim(icd10_code), '.', '')) AS c,               -- code with no dot or spaces
             trim(icd10_description) AS icd10_description                  -- description without stray spaces
      FROM diagnoses) AS d                                                 -- from every diagnosis row
GROUP BY c                                                                 -- one row per tidied code
ON CONFLICT (icd10_code) DO UPDATE SET icd10_description = EXCLUDED.icd10_description;  -- refresh it

INSERT INTO dim_procedure (cpt_code, cpt_description)                     -- one row per procedure
SELECT trim(cpt_code), min(trim(cpt_description))                         -- the one description (see header)
FROM procedures                                                            -- from every procedure row
GROUP BY trim(cpt_code)                                                    -- one row per code
ON CONFLICT (cpt_code) DO UPDATE SET cpt_description = EXCLUDED.cpt_description;  -- refresh it

DO $$                                                                      -- warn, do not fail, on conflicts
DECLARE conflicts integer;                                                 -- codes with 2+ descriptions
BEGIN                                                                      -- start of the check
  SELECT count(*) INTO conflicts FROM (                                    -- count them across both code types
    SELECT 1 FROM diagnoses GROUP BY upper(replace(trim(icd10_code), '.', ''))  -- per tidied code
    HAVING count(DISTINCT trim(icd10_description)) > 1                     -- a diagnosis code, 2+ descriptions
    UNION ALL                                                              -- plus
    SELECT 1 FROM procedures GROUP BY trim(cpt_code)                       -- per procedure code
    HAVING count(DISTINCT trim(cpt_description)) > 1) AS c;                -- a procedure code, 2+ descriptions
  IF conflicts > 0 THEN                                                    -- only speaks up when it matters
    RAISE WARNING  -- shown in the refresh output; the refresh carries on
      '% code(s) have more than one description; the first alphabetically was kept.', conflicts;
  END IF;                                                                  -- end of the warning
END $$;                                                                    -- end of the check
