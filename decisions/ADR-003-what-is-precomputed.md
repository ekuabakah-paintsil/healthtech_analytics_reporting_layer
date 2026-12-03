# ADR-003: Pre-compute summary tables for questions 1, 2 and 4, and readmission flags (not a summary table) for question 3

- **Status:** Accepted
- **Date:** 2026-12-03
- **Decision owner:** Ekua Micah Abakah-Paintsil

## Context

All four questions were too slow against the clinical schema: 1.3 to 5.3 seconds at today's scale (factor 4) and 5.8 to 27 seconds at three times it (factor 12), warm medians. The brief asks for answers fast enough to pull up mid-meeting, and for question 1 "instantly", but sets no number. I set the target as:

- **Question 1:** under 100 ms ("instantly").
- **Questions 2 to 4:** under 2 seconds at p95, at factor 12 (three times today's volume).

Two seconds is short enough that nobody waits in a meeting; p95 rather than median means the target holds on a bad run, not just a typical one.

Each question's cost comes from a different place. Questions 1, 2 and 4 group hundreds of thousands of rows into a few hundred answers that only change when the data is refreshed. Question 3's cost is comparing every discharge with the same patient's later visits, about 3.4 million pairs at factor 4.

## Decision

The nightly load pre-computes a summary table for questions 1, 2 and 4 (`agg_specialty_month`, `agg_dx_px_pair`, `agg_revenue_month`). For question 3 it pre-computes the expensive part, whether each visit was readmitted, as flags on every visit (`readmitted_literal`, `is_index_stay_standard`, `readmitted_standard`), and the question counts those flags when it is asked.

## Alternatives considered

### Alternative A: A readmission summary table as well (`agg_readmission_specialty`)

- **How it would work:** The load also counts discharges and readmissions per specialty, for both definitions, into a table of about 26 rows. Question 3 reads that table.
- **Why it is attractive:** Question 3 would answer in a few milliseconds, like the others, at any scale. About 15 lines of SQL.
- **Why rejected:** It answers only one shape of the question: rate by specialty. The readmission penalty and the definition's holes (see `data_findings.md`, F-02) mean Dr Mensah's team will want the same rate by month, by visit type, by provider and under either definition. Each shape would need its own summary table, rebuilt every night, and each table is another copy of the same numbers that must agree. The flags answer every shape from one place, inside the target.

### Alternative B: Work out readmissions when the question is asked

- **How it would work:** No flags; question 3 compares visits at query time, as it does against the clinical schema.
- **Why it is attractive:** Nothing to maintain; a change to the definition takes effect immediately.
- **Why rejected:** 7.0 seconds at factor 12 (warm median). Misses the target by more than three times.

### Alternative C: Flags only, no summary tables for questions 1, 2 and 4

- **How it would work:** Questions 1, 2 and 4 group the fact table and bridges when asked.
- **Why it is attractive:** Fewer tables; any grouping is possible.
- **Why rejected:** Question 2 would still join 1.3 million diagnosis rows to procedure rows at factor 12, and question 1 has a stricter "instantly" target. Their shapes are fixed by the brief, so a summary table loses nothing.

### Alternative D: No reporting layer, only indexes on the clinical tables

- **How it would work:** Add indexes on every join column of the clinical tables and run the same questions against them.
- **Why it is attractive:** Nothing new to build, load or explain. Half the team proposed it.
- **Why rejected:** Measured on a copy (`alternative/indexes_only.sql`, `measurement_report.md`): at factor 12 the questions still took 1.9 to 8.9 seconds (warm median), and none met the target. The reports read every row, which indexes do not avoid. Indexes on the clinical database would also slow every write the bedside systems make.

## Consequences

- **What this buys:** Questions 1, 2 and 4 answer in 2 to 4 ms at factor 12 (were 5.8 to 27 s). Question 3 answers in 1.27 s median, 1.85 s p95 at factor 12 (was 7.0 s), and the standard-style version in 0.57 s (was 4.7 s). All four meet the target. Readmissions can be sliced any way without new tables.
- **What this costs:** Question 3 is now the slowest answer, and it grew about six times from factor 4 to 12 while the data grew three times, because the visit table no longer fits in the small server's memory. The summary tables and flags are only as fresh as the last refresh.
- **What it costs the client if I am wrong:** If the team only ever needs readmissions by specialty, a summary table would have been simpler and faster. The cost is a wait of under 2 seconds instead of under a tenth of a second, and about 15 lines to add later.
- **What would make me revisit this:** Question 3's p95 passing 2 seconds as the data grows (at today's growth of about 20% a year, factor 12 is roughly six years ahead); a tighter target; or the penalty calculation settling on one fixed report, in which case a summary table for that report is the better fit.

## What this survives

- A new way to slice readmissions (by month, visit type, provider, department): no change needed.
- Three times today's volume: all four questions stay inside the target.
- A change to the readmission definition: one change in the load (`load/05_encounter_flags.sql`), applied on the next refresh; the questions do not change.
- It does not survive growth well beyond three times today's volume for question 3 without adding Alternative A.
