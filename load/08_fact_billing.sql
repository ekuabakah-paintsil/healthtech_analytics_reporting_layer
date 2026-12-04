-- 08_fact_billing.sql: reloads fact_billing, one row per bill. Bills with no visit are kept
-- (specialty 0, has_encounter = false) so revenue still matches the source. A bill with
-- the same visit, amount and date as an earlier one is flagged, not deleted (F-04).
-- Why that key: the billing table has no provider, line-item or service-code column, so visit,
-- amount and date are the finest description of a charge the source offers. A real second
-- charge on the same day for the same amount cannot be told apart, so the flag means
-- "possible", and nothing is removed. Key 0 is guaranteed: specialty_key is a foreign key
-- to dim_specialty (ddl/06), so the refresh fails if the unknown row (load/01) is missing.

SET search_path TO reporting, clinical;  -- write to reporting, read from clinical

DELETE FROM fact_billing;                                       -- clear, then reload in the same transaction

INSERT INTO fact_billing  -- columns in table order
SELECT b.billing_id,                                            -- bill ID
       b.encounter_id,                                          -- its visit, kept even if missing
       coalesce(f.specialty_key, 0),                            -- the visit's specialty, 0 if no visit
       b.billed_at,                                             -- billing date key
       b.payer_type, b.payment_status,                          -- as recorded
       b.charge_amount, b.paid_amount,                          -- amounts
       f.encounter_id IS NOT NULL,                              -- has_encounter
       row_number() OVER (PARTITION BY b.encounter_id, b.charge_amount, b.billed_at  -- number bills with the same visit, amount, date
                          ORDER BY b.billing_id) > 1            -- possible_duplicate: not the first
FROM billing b                                                  -- every bill
LEFT JOIN fact_encounter f ON f.encounter_id = b.encounter_id;  -- its visit, if it exists
