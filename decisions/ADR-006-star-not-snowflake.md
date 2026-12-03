# ADR-006: Keep the hospital inside the department dimension (a star, not a snowflake)

- **Status:** Accepted
- **Date:** 2026-12-03
- **Decision owner:** Ekua Micah Abakah-Paintsil

## Context

In the clinical schema the hospital name is repeated on every department row, with no hospitals table. Normal-form rules say a fact should be stored once, which points to a separate hospital table. A reporting layer has different priorities: it is read far more than written, and only the load writes to it. Today there are 3 hospitals and 33 departments, and each hospital has exactly one name (`schema_diagnosis/05`).

## Decision

`dim_department` carries the hospital's ID and name on each department row. There is no separate hospital table. The same applies to `dim_provider`, which carries its department and hospital names.

## Alternatives considered

### Alternative A: A separate `dim_hospital` table (a snowflake)

- **How it would work:** `dim_department` points to `dim_hospital`, which stores each name once.
- **Why it is attractive:** Fully normalised: the name cannot disagree with itself, and a renamed hospital is one change.
- **Why rejected:** Every question by hospital needs one more join, and the diagram gains a level that a reader has to follow. The risk it removes, two names for one hospital, cannot happen here: only the load writes to this table, and it copies the name from one place on every refresh.

## Consequences

- **What this buys:** One join from any fact to its department and hospital. A simpler diagram for the people who will maintain this after me.
- **What this costs:** The hospital name is stored 33 times instead of 3. A renamed hospital is updated on every department row, which the load does automatically on the next refresh.
- **What it costs the client if I am wrong:** If hospitals gain many attributes of their own (address, region, bed count), the department table grows wide with repeated data, and a separate table would become worth the extra join.
- **What would make me revisit this:** Hospitals needing their own attributes, or reports that are mostly about hospitals rather than departments.

## What this survives

- A hospital being renamed: the next refresh updates every department row.
- New hospitals and departments: added by the same load.
- The clinical schema keeping its own repeated hospital names: the reporting layer does not depend on them being consistent, because it copies them on every refresh.
