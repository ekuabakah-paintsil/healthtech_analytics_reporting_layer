# Data findings — HealthTech Analytics

## Summary

The clinical schema records every visit but enforces almost nothing. Each table has a primary key and nothing else: no foreign keys, no rules on allowed values, and no index on any column the tables are joined on. As a result the data contradicts itself in ways that change the answers to all four questions, and every question reads whole tables to get there.

The four questions were answered against the clinical schema as it is (`questions/`). Data findings below are measured on the unscaled sample (138,688 encounters). Timings were measured at the default scale factor (4) and at three times it (12), on the lab server (PostgreSQL 16.15, 1 CPU, 1 GB memory, `shared_buffers` 128MB), as one cold run plus five warm runs, output discarded (`timing/time_questions.py`).

| Question | Factor 4: cold / warm median | Factor 12: cold / warm median |
|---|---|---|
| Q1 Specialty volume by month | 1.9 s / 1.5 s | 5.0 s / 4.7 s |
| Q2 Diagnosis–procedure pairs | 3.9 s / 3.2 s | 11.1 s / 12.2 s |
| Q3 Readmission rate (brief's wording) | 1.6 s / 1.2 s | 3.9 s / 3.5 s |
| Q3b Readmission rate (standard-style) | 0.5 s / 0.5 s | 1.8 s / 2.0 s |
| Q4 Revenue by specialty by month | 1.5 s / 2.0 s | 3.9 s / 5.8 s |

None is fast enough to pull up mid-meeting, and with three times the data every median grows about three to four times (Q2 from 3.2 s to 12.2 s). Plans for each run are in `results/timings/plans/`.

The six highest-risk findings are: specialty recorded in two places that disagree (F-01), a readmission definition whose wording changes which specialty looks worst (F-02), diagnosis codes written in three formats (F-03), billing that does not line up with visits (F-04), no indexes or keys (F-05), and no provider department history (F-06).

## Reconciliation

| Stage | Rows | Delta | Reason |
|---|---|---|---|
| encounters.csv | 138,688 | | Sample as shipped |
| clinical.encounters after load | 138,688 | 0 | Every row loaded |
| Q1: visits counted | 138,688 | 0 | Every visit has a known specialty on the visit itself |
| Q3: discharges judged (brief's wording) | 138,123 | −565 | Visits never closed: no discharge date to measure 30 days from |
| Q3b: index stays judged (standard-style) | 24,570 | −113,553 | Not inpatient, invalid discharge date, died, left against advice, transferred out, or discharged in the last 30 days of the data |
| billing.csv | 136,612 | | Sample as shipped |
| clinical.billing after load | 136,612 | 0 | Every row loaded |
| Q4: bills placed in a specialty | 136,301 | −311 | Bill points at a visit that does not exist; reported as "(no matching encounter)", not dropped |

## Findings, ranked by risk

### F-01: A visit's specialty is recorded in two places, and they disagree — Severity: High

- **What it is:** `encounters.specialty_id` is a copy written by the front end; the provider also has a specialty. Nothing says which is right.
- **How I detected it:** `profiling/06_copies_that_disagree.sql`, `schema_diagnosis/05_dependency_checks.sql`.
- **Scale:** 1,397 visits (1.0% of visits with a known provider) disagree with their provider's specialty; 333 of 536 provider IDs have visits filed under more than one specialty.
- **Effect on the client's number:** Q1 volumes, Q3 rates and Q4 revenue per specialty all change depending on which source is used.
- **What I did about it:** All four questions use the specialty written on the visit. Recorded as a decision for the reporting layer.
- **Residual risk:** If the provider's specialty is the true one, about 1% of activity and revenue sits under the wrong specialty.

### F-02: The readmission definition has holes that change the ranking — Severity: High

- **What it is:** "A discharge followed by a new encounter within 30 days" counts any visit type, planned returns, deaths, transfers, same-day transfers and follow-up clinic visits, and cannot judge discharges in the last 30 days of data.
- **How I detected it:** Wrote the brief's wording (`q3`) and a standard-style version (`q3b`) and compared them.
- **Scale:** Network rate 24.72% under the brief's wording against 10.37% under the standard-style rules. 4,961 visits are marked as planned readmissions; 1,490 returns happen on the day of discharge.
- **Effect on the client's number:** The definition reverses the ranking: Oncology is the worst specialty under the brief's wording (27.46%) and the best under the standard-style rules (8.03%), because routine treatment visits count as readmissions.
- **What I did about it:** Reported both versions side by side, with each hole listed in the query.
- **Residual risk:** Planned returns are only known from one discharge field; same-day order is a guess because the schema stores dates, not times.

### F-03: Diagnosis codes are written in three formats — Severity: High

- **What it is:** ICD-10 codes are entered by hand in more than one system, with and without the dot.
- **How I detected it:** `profiling/05_icd10_codes.sql`, `schema_diagnosis/05_dependency_checks.sql`.
- **Scale:** 202,341 rows with the dot (I50.9), 15,114 with it missing (I509), 38,157 three-character codes. 17 of 20 conditions appear in two spellings.
- **Effect on the client's number:** Without tidying, one condition is counted as two and its combinations in Q2 are split and under-ranked.
- **What I did about it:** Q2 removes dots and spaces and upper-cases codes before counting.
- **Residual risk:** Low once codes are tidied; descriptions are consistent per code.

### F-04: Billing does not line up with visits — Severity: High

- **What it is:** Bills that point at no visit, visits with no bill, and visits billed twice for the same amount on the same day.
- **How I detected it:** `profiling/03_orphan_references.sql`, `profiling/10_bills_per_encounter.sql`, `profiling/11_duplicates.sql`, `schema_diagnosis/04_relationship_cardinality.sql`.
- **Scale:** 311 bills (636,177.56 charged, 0.24% of all charges) point at visits that do not exist. 420 visit, amount and date combinations are billed twice (872,820.60 in the second bills, 0.33%). 2,806 visits have no bill.
- **Effect on the client's number:** Q4 revenue includes money it cannot place in a specialty, and possibly double-counts the repeated bills.
- **What I did about it:** Q4 keeps orphan bills under "(no matching encounter)" and sums every bill; both are stated in the query.
- **Residual risk:** If the repeated bills are duplicates, revenue is overstated by up to 0.33%.

### F-05: No indexes, no foreign keys, no rules — Severity: High

- **What it is:** Only the eight primary keys are declared. No foreign keys, no unique or check rules, NOT NULL only on primary keys, and no index on any of the ten join columns.
- **How I detected it:** `schema_diagnosis/01_column_catalog.sql`, `02_constraint_summary.sql`, `03_join_columns_without_index.sql`; query plans in `results/timings/plans/`.
- **Scale:** Every plan reads whole tables; sorts spill to disk on the 1 GB server; Q3 compares 3.4 million pairs of visits at factor 4.
- **Effect on the client's number:** Every answer takes 0.5–3.2 s at today's scale and up to 12.2 s at three times it (Summary table). Nothing prevents the bad references in F-04 and F-07.
- **What I did about it:** Nothing in the clinical schema, which must not be touched. The reporting layer will carry its own keys and indexes.
- **Residual risk:** The clinical schema stays slow and unprotected; only reports move.

### F-06: Provider department history is not kept — Severity: High

- **What it is:** `providers.department_id` holds only the current department. `encounters.department_id` was added in a system upgrade and is empty before it.
- **How I detected it:** `profiling/09_department_by_month.sql`, `schema_diagnosis/05_dependency_checks.sql`.
- **Scale:** Every visit before 1 July 2025 has no department (57,434 visits, 41.4%); every visit from that date has one. Since then, 37 provider IDs appear in more than one department; 29 of them are known providers, and for all 29 the latest department matches their current one. The other 289 known providers match their current department on every visit.
- **Effect on the client's number:** Any report by department before July 2025 can only use today's department, which is wrong for providers who moved.
- **What I did about it:** Measured what is recoverable; the history design is an ADR for the reporting layer.
- **Residual risk:** Departments before July 2025 cannot be recovered from this data.

### F-07: Visits point at unknown patients and providers — Severity: Medium

- **What it is:** Patient and provider IDs on visits that match no row.
- **How I detected it:** `profiling/03_orphan_references.sql`.
- **Scale:** 95 visits (92 unknown patient IDs); 240 visits (218 unknown provider IDs).
- **Effect on the client's number:** Small; these visits still carry a specialty, so Q1 and Q3 include them. Any report needing the patient's or provider's details loses them.
- **What I did about it:** Kept them in all four answers.
- **Residual risk:** Low.

### F-08: Dates contradict each other — Severity: Medium

- **What it is:** Discharges before admissions, unclosed visits, visits before birth, impossible birth dates, and treatment dated outside its visit.
- **How I detected it:** `profiling/07_date_ranges.sql`, `profiling/08_date_logic.sql`, `profiling/13_length_of_stay.sql`.
- **Scale:** 180 discharges before admission; 565 visits never closed; 139 visits before the patient's birth; 28 birth dates after the extract ends and 70 before 1900; 314 diagnoses and 159 procedures dated outside their visit; 112 procedures after the extract ends.
- **Effect on the client's number:** Mainly Q3: bad discharge dates can create or hide readmissions.
- **What I did about it:** Q3b excludes discharges before admission; both Q3 versions leave out unclosed visits.
- **Residual risk:** Medium for any report using length of stay or age.

### F-09: Visits with nothing recorded — Severity: Medium

- **What it is:** Visits with no diagnosis, no procedure and no bill.
- **How I detected it:** `schema_diagnosis/04_relationship_cardinality.sql`, then a check that the three groups are the same visits.
- **Scale:** 2,806 visits (2.0%), mostly outpatient (2,279).
- **Effect on the client's number:** Q1 counts them as activity; they may be cancellations or no-shows.
- **What I did about it:** Counted them in Q1, flagged here.
- **Residual risk:** Q1 volumes may be overstated by up to 2%.

### F-10: Possible duplicate patients — Severity: Medium

- **What it is:** Different patient IDs with the same name and date of birth.
- **How I detected it:** `profiling/11_duplicates.sql`.
- **Scale:** 462 groups (463 extra rows).
- **Effect on the client's number:** Distinct patients in Q1 are slightly overstated; a person's readmission in Q3 is missed if their visits are split across two IDs.
- **What I did about it:** Nothing merged; there is no national ID or record number to confirm a match.
- **Residual risk:** Low in volume, but each case is a patient whose history is split.

### F-11: Repeated diagnosis rows and more than one primary diagnosis — Severity: Medium

- **What it is:** The same diagnosis entered twice on one visit, and visits with two "main" diagnoses.
- **How I detected it:** `profiling/11_duplicates.sql`, `profiling/12_diagnoses_per_encounter.sql`.
- **Scale:** 2,100 repeated diagnosis rows; 1,515 visits with more than one primary diagnosis.
- **Effect on the client's number:** Q2 would over-count if rows were summed rather than counted once per visit.
- **What I did about it:** Q2 counts each pair once per visit.
- **Residual risk:** Low for Q2; any report by primary diagnosis must choose one.

### F-12: Payment status contradicts the amounts — Severity: Medium

- **What it is:** `payment_status` is stored separately from the amounts it should describe.
- **How I detected it:** `schema_diagnosis/06_payment_status_vs_amounts.sql`, `profiling/10_bills_per_encounter.sql`.
- **Scale:** 9,056 bills marked "paid" with nothing paid; 577 bills paid more than charged; 141 charges of zero or less. Every status contains every kind of amount pattern.
- **Effect on the client's number:** Revenue built from the status would be wrong.
- **What I did about it:** Q4 uses the amounts, not the status.
- **Residual risk:** Low for Q4; "written off" cannot be checked against the amounts.

### F-13: Patient sex coded ten ways — Severity: Low

- **What it is:** Free text from different systems: M, m, Male, 1, F, f, Female, 2, U, empty.
- **How I detected it:** `profiling/04_coded_values.sql`, `profiling/15_sex_codes.sql`, `profiling/16_sex_vs_first_name.sql`.
- **Scale:** 3,372 empty and 3,403 "U"; about half of patients with a known sex have one that contradicts the usual sex of their first name.
- **Effect on the client's number:** None of the four questions uses sex.
- **What I did about it:** Mapped to one code in profiling; reported only.
- **Residual risk:** Any future report by sex is unreliable.

### F-14: City and region disagree — Severity: Low

- **What it is:** The region recorded for a patient is not the region their city is in.
- **How I detected it:** `profiling/17_city_vs_region.sql`.
- **Scale:** About 90% of patients; every city appears in all ten regions.
- **Effect on the client's number:** None of the four questions uses location.
- **What I did about it:** Reported only.
- **Residual risk:** Any future report by region is unreliable.

### F-15: Names written inconsistently — Severity: Low

- **What it is:** First names in two casings and last names with extra spaces.
- **How I detected it:** `profiling/18_text_casing.sql`.
- **Scale:** 238 first names in capitals (56 spellings of 28 names); 277 last names with extra spaces (50 spellings of 25 names).
- **Effect on the client's number:** None directly; it hides duplicate patients unless names are tidied before matching.
- **What I did about it:** Duplicate checks compare names lowercased and trimmed.
- **Residual risk:** Low.

## Looked wrong, is not wrong

| Apparent problem | Why it looks wrong | Why it is actually fine |
|---|---|---|
| 54,152 visits (39%) have no procedure | Every visit might be expected to record a treatment | Most are outpatient consultations, where no procedure is performed |
| 3,649 visits are in a department other than the provider's current one | The department on the visit "disagrees" with the provider | The provider's department is current only; the visit records where they worked at the time (F-06) |
| Department empty on every visit before July 2025 | 41% of visits have no department | The field was added in a system upgrade; the gap is documented and clean-edged |
| Hospital name repeated on every department row | Repeated data can contradict itself | Each hospital has exactly one name today (0 conflicts) |
| Outpatient visits end the same day | Zero-day stays look like missing data | Same-day discharge is normal for outpatient care |
| 14 patients have no visits | A patient record with no activity | Registered patients who were not seen in the extract window |

## Could not verify

- What the numeric sex codes mean: 1 and 2 were read as male and female, which is an assumption.
- Whether the 420 repeated bills are duplicates or genuine second charges.
- Whether the 2,806 empty visits are cancellations, no-shows or missing data.
- Which specialty source the business treats as correct (F-01).
- Which readmissions were planned, beyond the one discharge field that says so.
- Provider departments before July 2025.
- Whether the 462 name and birth-date pairs are the same people.
- The order of visits on the same day, as no times are recorded.
- The currency of the billing amounts.
- Whether a patient with 36 visits in two years is a genuine frequent patient or several people under one ID.
