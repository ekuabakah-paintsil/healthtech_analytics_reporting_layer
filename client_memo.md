# Memo to Efua

**From:** Ekua Micah Abakah-Paintsil
**Date:** 3 December 2026
**Subject:** The reporting layer: what it answers, what I found, and what I need you to decide

## What I found

The clinical system records care accurately but checks almost nothing, so its data contradicts itself in ways that change your answers. Three matter most:

- **The readmission definition decides the winner.** Read as worded ("any new visit within 30 days"), the network rate is 25% and cancer care looks worst. Counting only unplanned hospital returns, as readmission measures usually do, it is 10% and cancer care looks best, because routine treatment visits stop counting as failures.
- **A visit's specialty is recorded twice,** and the two disagree on 1 visit in 100.
- **Billing does not fully line up with visits.** 0.24% of charges point at visits that do not exist, and 0.33% look billed twice.

Fifteen problems in total, ranked by risk, are in the findings report. Several things that look wrong are not, and are listed there too.

## What I built

| What you asked for | Status | Evidence |
|---|---|---|
| The four questions, fast enough for a meeting | Done. At three times today's volume, answers that took 5 to 27 seconds now take under 2 seconds; three of them take under a hundredth of a second | Measurement report |
| The clinical system never touched | Done. The reporting layer only reads from it, at night | Load scripts |
| Provider department history, from now on | Done. Every move is recorded with its date from the first refresh | Decision note 4 |
| How much past history is recoverable | Partly. Where each visit happened is known from July 2025. Who moved, and when, is only partly known. Before July 2025 it is lost | Decision note 4 |
| The holes in the readmission definition | Done. Both versions are calculated side by side, with each hole listed | Findings report |
| A documented refresh schedule | Built and tested; the nightly time needs agreeing with your database administrator | Read-me |
| Understandable from a diagram and the reasoning | Two diagrams (before and after) and six decision notes, one per choice | Diagram and decision notes |

## What I recommend

1. **Decide which readmission definition the penalty uses,** with your compliance lead, before anyone reports a rate. I suggest the stricter one.
2. **Confirm which specialty counts:** the one on the visit (what I used) or the doctor's.
3. **Ask the billing team about the repeated bills** before quoting revenue to the board.
4. **Name one person to own the nightly refresh** and check each morning that it ran.
5. **Do not move to a different database product.** Your reports were slow because of how the data was arranged, not because of the product, and the reporting layer has fixed that on your existing system. I also tested the other proposal, adding speed-ups to the clinical system, on a copy: the reports still took 2 to 9 seconds, and every bedside update would get slower, which is the risk your database administrator is protecting against.
6. **Ask the clinical system's owners** to record times as well as dates, and which diagnosis each procedure treated. Both gaps limit what any report can say.

## What I could not stand behind

- Which department a doctor worked in before July 2025.
- Whether the repeated bills are mistakes or genuine second charges.
- Which returns were planned, beyond one field that says so.
- The pairs of conditions and treatments show what was recorded on the same visit, not what treated what.
- Speeds were measured on a laptop at up to three times today's volume, not on your servers and not beyond that.
