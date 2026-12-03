# ADR-004: Track provider department history as Type 2 from now on; recover the past only from the visits themselves

- **Status:** Accepted
- **Date:** 2026-12-03
- **Decision owner:** Ekua Micah Abakah-Paintsil

## Context

Compliance requires that reports about the past show where a provider was at the time, not today. The clinical schema keeps only each provider's current department (`providers.department_id`, overwritten on a move). Visits gained their own `department_id` in a system upgrade: every visit before 1 July 2025 has none (57,434 visits, 41.4%), and every visit from that date has one (`data_findings.md` F-06). The brief asks how much of the history is recoverable, with evidence and a confidence level.

## Decision

`dim_provider` is a Type 2 dimension: when a provider's department changes, the load closes the current row (valid to yesterday) and opens a new one (valid from today), in the same transaction as the rest of the refresh. Each provider's first row is valid from 1900-01-01 with their department on the day tracking began. Separately, every visit row carries the department recorded on the visit itself, so a report by department uses where the visit actually happened.

## How much of the past is recoverable

| Period | What can be known | Confidence | Evidence |
|---|---|---|---|
| From the first refresh onward | Every department change, with its date | High | Type 2 load, tested: a change closes the old row and opens a new one |
| 1 July 2025 to today, by visit | The department each visit happened in | High | Every visit in this period has a department |
| 1 July 2025 to today, by provider | Who stayed put, and who worked in more than one department | Medium | 289 of 318 providers appear in one department only, always their current one. 29 appear in two, and for all 29 the latest matches their current department, which fits a move. Their visits in the two departments overlap in time, so the move date cannot be pinned down |
| Before 1 July 2025 | Nothing direct | Low | No department on visits; the provider table holds today's value only. Assuming today's department would be right for the 91% who did not move since July 2025, but that is an assumption, not evidence |

In one line: **partially recoverable.** Visit-level history from July 2025 is complete; who moved and when is partly recoverable; everything before July 2025 is lost.

## Alternatives considered

### Alternative A: Rebuild past provider versions from the visits

- **How it would work:** Read each provider's visits since July 2025 and create a version every time their visit department changes.
- **Why it is attractive:** `dim_provider` would show history from day one.
- **Why rejected:** For the 29 providers seen in two departments, the visits overlap in time, so this would invent move dates the data does not contain. The visit's own department already answers "where did this visit happen" without guessing.

### Alternative B: Type 1, keep only the current department

- **How it would work:** Overwrite the department on each refresh, as the clinical schema does.
- **Why it is attractive:** One row per provider; simplest to load and query.
- **Why rejected:** It repeats the problem compliance has flagged: every past report would move with the provider.

### Alternative C: A daily snapshot of all providers

- **How it would work:** Store a full copy of the provider table every day.
- **Why it is attractive:** Very simple to load; any past day can be looked up.
- **Why rejected:** 318 rows a day for a change that happens a few times a year. Type 2 stores the same information as one row per change.

## Consequences

- **What this buys:** From the first refresh, every move is recorded with its date, and reports can show where a provider was on any date. Reports by department are right for every visit since July 2025 because they use the visit's own department.
- **What this costs:** Visits look up the provider version valid on their admission date, a range join rather than a simple key match. The first version of every provider covers 1900 to the first move, which reads as "unknown before tracking began", not as fact. Department reports before July 2025 show "(not recorded before July 2025)".
- **What it costs the client if I am wrong:** If a provider moved before July 2025, any report attributing their earlier work to a department is wrong, and nothing in the data can show it. That is stated in the client memo as something I could not verify.
- **What would make me revisit this:** HR or rota records with dated department changes, which would let past versions be rebuilt from evidence rather than inference.

## What this survives

- A provider moving any number of times: one new row each time.
- A same-day correction: the version opened today is corrected in place (tested; without this, the refresh failed).
- The refresh being run twice: an unchanged department creates no new row.
- A provider appearing on visits with no provider record: they get an inferred row and are kept.
