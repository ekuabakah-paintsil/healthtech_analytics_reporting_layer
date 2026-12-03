# ADR-001: One row of the central table is one visit, and bills get their own fact table

- **Status:** Accepted
- **Date:** 2026-12-03
- **Decision owner:** Ekua Micah Abakah-Paintsil

## Context

A star schema needs one sentence that says what a row of its central table means: the grain. Every count and sum depends on it. The four questions are about visits (volume, readmissions), conditions and treatments on a visit (pairs), and money (revenue). They do not all sit at the same level: a visit has 0 to 6 diagnoses, 0 to 3 procedures and 0 to 2 bills, and some bills point at no visit at all (311 in the sample, `data_findings.md` F-04).

## Decision

`fact_encounter` holds one row per visit (encounter). Bills are a different event with their own date and amounts, so they get a second fact table, `fact_billing`, at one row per bill. Both share the specialty and date dimensions, so visits and revenue can be compared side by side.

## Alternatives considered

### Alternative A: Put revenue on the visit row

- **How it would work:** Sum each visit's bills and store charged and paid on `fact_encounter`.
- **Why it is attractive:** One fact table; question 4 is a sum over visits.
- **Why rejected:** Question 4 groups by the month a bill was issued, which is not always the admission month; that date would be lost. The 311 bills with no visit would have nowhere to go, so revenue would no longer match the source. Repeated bills (420) could no longer be flagged one by one.

### Alternative B: One row per diagnosis, or per diagnosis and procedure

- **How it would work:** The central table holds one row per diagnosis (or per pair), with the visit's details repeated.
- **Why it is attractive:** Question 2 becomes a simple count.
- **Why rejected:** Every visit-level count would need DISTINCT, and any sum over it double-counts: one visit produces up to 15 diagnosis-procedure rows (`schema_diagnosis/04`). Question 2 is handled by bridges instead (ADR-002).

## Consequences

- **What this buys:** Visit counts and readmission rates are simple counts of rows. Revenue reconciles to the source to the cent. Each table has one meaning, so nobody has to remember which columns repeat.
- **What this costs:** Two fact tables to load and explain. A question mixing visits and money must aggregate each side first and then combine them, never join the two fact tables row by row.
- **What it costs the client if I am wrong:** If a future report needs line items within a bill, a third, finer fact table is needed. The two existing tables would not change.
- **What would make me revisit this:** Bills gaining line items, or a need to report a visit's revenue inside the visit table often enough that a pre-computed column pays for itself.

## What this survives

- Visits with no bill, bills with no visit, and visits with two bills.
- New questions about visits (by provider, department, length of stay) and about money (by payer, by status) without changing either table.
- Three times today's volume: the summary tables keep questions 1 and 4 at a few milliseconds (ADR-003).
