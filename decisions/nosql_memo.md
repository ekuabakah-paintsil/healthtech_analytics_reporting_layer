# Storage memo: should HealthTech move to MongoDB?

**For:** Dr Efua Mensah, Director of Clinical Informatics
**From:** Ekua Micah Abakah-Paintsil
**Date:** 2026-12-03

## Recommendation

Keep the clinical system and the reporting layer on PostgreSQL. Moving to MongoDB would not make the four reports faster than the reporting layer already does, and it would make the questions you have not asked yet harder to answer. Two small jobs do suit a document or key-value store, named below; neither is urgent, and neither needs a new product this year.

## What the data and the questions are like

Every record leans on others: a visit belongs to a patient and a provider, and has diagnoses, procedures and bills. Every question your leadership asks cuts across those links: by specialty, by month, by patient, by money. The four questions in the brief are known, but the readmission penalty will bring new ones nobody has written yet, such as rates by month, by provider, or under a different definition.

## Why that points to PostgreSQL

A document store is fast when you fetch and save one whole record at a time and nothing else depends on it. Analytics is the opposite: questions that cross many records in ways the designer did not plan for. In a document store, a question the documents were not shaped for means rewriting the documents or doing the joins in application code.

The slowness your team saw was not caused by the database product. It came from asking reporting questions of a schema built for recording care: no indexes on the links between tables, and every report reading every row. A reporting layer on the same PostgreSQL server fixes that. At three times today's volume, the four questions went from 5.8 to 27 seconds down to 2 milliseconds to 1.3 seconds.

The reporting layer is itself "query-first" design, the idea that attracts people to MongoDB: data shaped around the questions, with totals worked out in advance. It just keeps the rules that stop clinical data contradicting itself.

One trade-off often raised in this debate, between consistency and availability when servers lose contact with each other, does not apply: the reporting layer runs on one server, and one server cannot lose contact with itself.

The other answer would be right if the main work were storing and fetching whole records by ID at very high volume, with few questions across them, or if one server could no longer hold the data. Neither is true: two years of data fit comfortably on the existing server, and three times today's volume still answers inside two seconds.

## Where a document or key-value store does fit

- **Saved report results.** A finished report (this month's specialty volumes) is a self-contained document fetched by name. A key-value store is a natural cache for dashboards that many people open at once.
- **An append-only log of refreshes and data checks.** Each run writes one record of what it did, how long it took and what it found. Nothing joins to it, and its shape can change over time.

Both work well in PostgreSQL today, which can also store documents. A separate product becomes worth it only if these grow much larger than they will be this year.

## What this costs, and what I could not verify

- **The cost of my recommendation:** fifteen more tables (fourteen for the reports and a log of every refresh), a nightly refresh, and someone on your team who owns it and checks that it ran.
- **On the other half of your team's proposal, adding indexes to the clinical database:** I measured it on a copy of the clinical tables. At three times today's volume the four questions still took 1.9 to 8.9 seconds, against 2 milliseconds to 1.3 seconds for the reporting layer, and every index adds work to every write the bedside systems make, which is the risk the DBA is guarding against. The reporting layer gets the speed without touching that system.
- **Not tested:** I have not built the reports in a document store, so the comparison is reasoned, not measured. I have tested at three times today's volume, not ten.
- **One risk to keep in mind** if a distributed store is ever proposed for clinical records: such systems can accept an update before every copy has it, so a reader may briefly see the old value. For a shopping cart that is fine; for a medication record it is a conversation with your compliance officer.
