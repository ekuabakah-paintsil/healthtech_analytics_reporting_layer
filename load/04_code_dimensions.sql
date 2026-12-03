-- 04_code_dimensions.sql: fills dim_diagnosis and dim_procedure, one row per code.
-- Diagnosis codes are tidied to the standard form: spaces and dots removed, letters
-- upper-cased, then the dot put back after the third character (I509 -> I50.9).

SET search_path TO reporting, clinical;  -- write to reporting, read from clinical

INSERT INTO dim_diagnosis (icd10_code, icd10_description)                 -- one row per condition
SELECT CASE WHEN length(c) > 3 THEN left(c, 3) || '.' || substr(c, 4)     -- put the dot back...
            ELSE c END,                                                    -- ...unless 3 characters only
       min(icd10_description)                                              -- one description per code
FROM (SELECT upper(replace(trim(icd10_code), '.', '')) AS c,               -- code with no dot or spaces
             trim(icd10_description) AS icd10_description  -- description without stray spaces
      FROM diagnoses) AS d                                                 -- from every diagnosis row
GROUP BY c                                                                 -- one row per tidied code
ON CONFLICT (icd10_code) DO UPDATE SET icd10_description = EXCLUDED.icd10_description;  -- refresh it

INSERT INTO dim_procedure (cpt_code, cpt_description)                     -- one row per procedure
SELECT trim(cpt_code), min(trim(cpt_description))                         -- one description per code
FROM procedures                                                            -- from every procedure row
GROUP BY trim(cpt_code)                                                    -- one row per code
ON CONFLICT (cpt_code) DO UPDATE SET cpt_description = EXCLUDED.cpt_description;  -- refresh it
