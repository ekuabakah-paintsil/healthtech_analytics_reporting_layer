# Improvement beyond the brief: a refresh log that refuses numbers it cannot reconcile

## The problem it solves

The reporting layer refreshes every night, but nothing told anyone whether it had. If a refresh failed, the reports would quietly show yesterday's figures; if a refresh loaded the wrong totals, the first person to notice might be a director in a meeting. That is the "black box that one analyst alone runs" Dr Mensah cancelled a contract over. The findings also showed how easily totals drift in this data: bills with no visit, repeated bills, visits with nothing recorded.

## What I built

Three small pieces, all in the reporting schema, none touching the clinical system:

- **A refresh log** (`ddl/09_refresh_log.sql`): one row per published refresh, recording when it ran, how long it took, the visit, bill and money totals on both sides, and the known problems it carried (bills with no visit, possible repeats).
- **A reconciliation gate** (`load/10_refresh_log.sql`): the last step of every refresh compares the reporting layer with the clinical system (number of visits, number of bills, total money charged). If any of them differ, the refresh is stopped and undone, so yesterday's correct numbers stay in place and the failure is visible.
- **A morning check** (`improvement/check_refresh.sql`): one command, one line: **OK** (refreshed in the last 26 hours and reconciled), **STALE** (last night's refresh did not run or was refused) or **NEVER**, with the time of the last refresh, how long it took and its totals.

Tested: a first check says NEVER; after a refresh it says OK with matching totals; a refresh made to lose one bill was refused and left the published data unchanged; a log two days old says STALE.

## What it is worth to Efua

- **Her team can trust a number before quoting it.** Every published refresh has been checked against the clinical system to the cent: on the sample, 138,688 visits, 136,612 bills and 265,274,207.01 charged on both sides.
- **A failed night is caught by a person at 8 a.m., not by a director at 10.** The owner she names for the refresh (memo recommendation 4) has a single check to run, with a clear answer.
- **Wrong numbers are never published.** A refresh that does not reconcile is refused, so the reports show slightly older correct figures instead of new wrong ones.
- **It makes the refresh schedule measurable.** Each night's duration is recorded, which is the evidence needed to agree the refresh time with the database administrator.

## What it cost

About an hour: one table, one load step and one query, 77 lines of SQL in total. The check adds well under a second to each refresh. The ongoing cost is a person running the morning check, or wiring it to an alert, and the log grows by one row a night.
