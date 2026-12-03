# ADR-005: A visit's specialty is the one recorded on the visit, not the provider's

- **Status:** Accepted
- **Date:** 2026-12-03
- **Decision owner:** Ekua Micah Abakah-Paintsil

## Context

Questions 1, 3 and 4 are all "by specialty". The clinical schema records a specialty in two places: on the visit (`encounters.specialty_id`, written by the front end) and on the provider (`providers.specialty_id`). They disagree on 1,397 visits, 1.0% of visits with a known provider, and 333 of 536 provider IDs have visits under more than one specialty (`data_findings.md` F-01). Nothing in the schema says which is correct.

## Decision

The reporting layer takes a visit's specialty from the visit. The provider's own specialty is kept on `dim_provider`, so the disagreement stays visible and can be reported.

## Alternatives considered

### Alternative A: Use the provider's specialty

- **How it would work:** Each visit is credited to the specialty of the provider who saw the patient.
- **Why it is attractive:** One specialty per provider is tidy, and providers are a smaller, more carefully kept list.
- **Why rejected:** 240 visits point at providers that do not exist, so they would have no specialty. A provider can see patients for another specialty (a covering doctor, a shared clinic), and the visit record is the only place that captures it. The provider's specialty is also today's value only, so it shares the history problem in ADR-004.

### Alternative B: Use the visit's specialty only where it agrees with the provider's

- **How it would work:** Disagreeing visits go to an "uncertain" bucket.
- **Why it is attractive:** Only certain data is counted.
- **Why rejected:** 1% of activity and revenue would sit outside every specialty, and nobody would know which specialty it belongs to. Leaders would see totals that do not add up.

## Consequences

- **What this buys:** Every visit has a specialty, including visits by unknown providers. The answers match what the clinical system's own front end recorded, which is what front-line staff see.
- **What this costs:** If the visit's specialty is the error rather than the provider's, about 1% of visits and their revenue sit under the wrong specialty.
- **What it costs the client if I am wrong:** About 1% of each specialty's volume, readmissions or revenue could belong elsewhere. That is small for ranking specialties, but could matter for a specialty near a penalty threshold.
- **What would make me revisit this:** The clinical team confirming that the provider's specialty is the authoritative one, or the disagreement growing beyond a few percent.

## What this survives

- Visits by providers with no provider record.
- A provider changing specialty: past visits keep the specialty they were recorded with.
- Switching to the provider's specialty later: it is already in `dim_provider`, so a report can use it without changing the load.
