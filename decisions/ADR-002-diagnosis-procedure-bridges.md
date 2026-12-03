# ADR-002: Diagnoses and procedures link to visits through two bridge tables, each pair counted once per visit

- **Status:** Accepted
- **Date:** 2026-12-03
- **Decision owner:** Ekua Micah Abakah-Paintsil

## Context

Question 2 asks which conditions and treatments go together. A visit has many diagnoses and many procedures, and the clinical schema links each of them only to the visit, never to each other. Joining a visit's diagnoses to its procedures multiplies rows: one visit produces up to 15 pairs, 1.71 on average (`schema_diagnosis/04`). Anything summed over that join is counted several times. On top of that, 2,100 diagnosis rows are repeats and 17 of 20 conditions are written in two spellings (`data_findings.md` F-03, F-11).

## Decision

Two bridge tables link each visit to its conditions (`bridge_encounter_diagnosis`) and procedures (`bridge_encounter_procedure`), with one row per visit and code. Codes are tidied first, so repeats and spellings collapse to one row. Question 2 counts visits per diagnosis-and-procedure pair, from a table the load pre-computes. Money is never summed through the bridges.

## Alternatives considered

### Alternative A: Join diagnoses to procedures when asked, as in the clinical query

- **How it would work:** No bridges; question 2 joins the source rows and counts distinct visits.
- **Why it is attractive:** Nothing new to build or load.
- **Why rejected:** 27 seconds at three times today's volume (warm median), and every query has to remember to tidy codes and count distinct visits. One forgotten DISTINCT double-counts.

### Alternative B: Keep only the primary diagnosis

- **How it would work:** Each visit carries one diagnosis on the fact table; no bridge for diagnoses.
- **Why it is attractive:** A one-to-one link, no fan-out at all.
- **Why rejected:** It throws away the other conditions (1.84 per visit on average), and 1,515 visits have more than one "primary" diagnosis, so the choice would be arbitrary. Question 2 is about conditions that go together, not only the main one.

### Alternative C: One fact row per diagnosis-and-procedure pair

- **How it would work:** A fact table at pair grain.
- **Why it is attractive:** Question 2 is a plain count.
- **Why rejected:** It is the double-counting join, stored. Covered in ADR-001.

## Consequences

- **What this buys:** Question 2 answers in 2 ms at three times today's volume (was 27 s). Each pair is counted once per visit by design. Any new question by condition or procedure has one clean place to start.
- **What this costs:** Two more tables to load. The pairs still only mean "recorded on the same visit": the data cannot say which diagnosis a procedure treated, and some top pairs make no clinical sense (heart failure with hip replacement). That caveat has to travel with the answer.
- **What it costs the client if I am wrong:** If the team reads the pairs as "treated for", they could draw clinical conclusions the data does not support. The memo to Dr Mensah says this in plain words.
- **What would make me revisit this:** The clinical system starting to record which diagnosis each procedure was for, which would allow a direct diagnosis-to-procedure link.

## What this survives

- New spellings of an existing code: the tidying rule collapses them.
- Repeated diagnosis or procedure rows on one visit.
- Questions by single condition or single procedure, not only pairs.
