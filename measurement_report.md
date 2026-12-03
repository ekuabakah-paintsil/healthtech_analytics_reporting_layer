# Query response time report

## Target

The brief asks for answers fast enough to pull up mid-meeting, and for question 1 "instantly", without setting a number. The target used here (reasoning in `decisions/ADR-003-what-is-precomputed.md`):

- **Question 1:** under 100 ms.
- **Questions 2, 3 and 4:** under 2 seconds.
- **Measured at p95, at three times today's volume** (scale factor 12), so the target holds on a slow run and at future growth, not only on a typical run today.

## Method

- **Hardware / container spec:** One PostgreSQL 16.15 container, 1 CPU, 1 GB memory, `shared_buffers` 128MB, all other settings default (`docker-compose.yml`). Docker Desktop on a Windows laptop.
- **Data:** The sample extract grown by `scale_up.py`. Scale factor 4 is 554,752 visits, close to production's ~500,000. Scale factor 12 is 1,664,256 visits, three times that.
- **What was timed, from which event to which event:** From psql sending the query to the server returning its last row, as reported by psql's `\timing`. The rows were discarded (`\o /dev/null`), so the time is the database's work, not printing. Each query is the real report query as written in `questions/` (before) and `reporting_questions/` (after), with no `count(*)` wrapper and no added `LIMIT`.
- **Runs, warm or cold, and which figure is reported:** For each query, the database was restarted to empty its cache, then the query ran 6 times in one session: 1 cold run and 5 warm runs. The **median of the 5 warm runs** is the headline figure; p95 and worst (including the cold run) are reported beside it. Every run is in `results/timings/timing_runs.csv`, the summary in `timing_summary.csv`, and each query's plan in `results/timings/plans/`.
- **How to reproduce:** With Docker running, from the project folder:

  ```powershell
  powershell -ExecutionPolicy Bypass -File timing\run_timings.ps1
  ```

  For each scale factor it generates the data, loads the clinical schema, builds and fills the reporting layer, then runs `timing/time_questions.py` on both query folders.

## Results

The reporting layer, all times in milliseconds.

| Scenario | Runs | Median | p95 | Worst | Target met? |
|---|---|---|---|---|---|
| Q1 specialty volume, factor 4 | 1 cold + 5 warm | 2.0 | 2.3 | 4.7 | Yes (under 100) |
| Q1 specialty volume, factor 12 | 1 cold + 5 warm | 3.9 | 4.3 | 9.3 | Yes (under 100) |
| Q2 diagnosis–procedure pairs, factor 4 | 1 cold + 5 warm | 1.1 | 1.2 | 5.3 | Yes |
| Q2 diagnosis–procedure pairs, factor 12 | 1 cold + 5 warm | 1.8 | 2.0 | 6.1 | Yes |
| Q3 readmissions (brief's wording), factor 4 | 1 cold + 5 warm | 217 | 261 | 261 | Yes |
| Q3 readmissions (brief's wording), factor 12 | 1 cold + 5 warm | 1,268 | 1,853 | 1,853 | Yes (under 2,000) |
| Q3b readmissions (standard-style), factor 4 | 1 cold + 5 warm | 99 | 107 | 107 | Yes |
| Q3b readmissions (standard-style), factor 12 | 1 cold + 5 warm | 565 | 656 | 656 | Yes |
| Q4 revenue, factor 4 | 1 cold + 5 warm | 1.3 | 1.6 | 4.3 | Yes |
| Q4 revenue, factor 12 | 1 cold + 5 warm | 2.5 | 3.1 | 5.4 | Yes |

Every question meets the target at both sizes. The answers are identical to the clinical-schema answers (all five result files compared; question 2 differs only in showing the dot in diagnosis codes).

## Before / after

Warm medians. Before = the same question against the clinical schema as it is; after = against the reporting layer.

| Query / stage | Before | After | Change |
|---|---|---|---|
| Q1 specialty volume, factor 4 | 1.3 s | 2.0 ms | about 640× faster |
| Q1 specialty volume, factor 12 | 5.8 s | 3.9 ms | about 1,500× faster |
| Q2 diagnosis–procedure pairs, factor 4 | 5.3 s | 1.1 ms | about 4,800× faster |
| Q2 diagnosis–procedure pairs, factor 12 | 27.0 s | 1.8 ms | about 15,000× faster |
| Q3 readmissions (brief's wording), factor 4 | 1.3 s | 217 ms | about 6× faster |
| Q3 readmissions (brief's wording), factor 12 | 7.0 s | 1.27 s | about 6× faster |
| Q3b readmissions (standard-style), factor 4 | 964 ms | 99 ms | about 10× faster |
| Q3b readmissions (standard-style), factor 12 | 4.7 s | 565 ms | about 8× faster |
| Q4 revenue, factor 4 | 3.3 s | 1.3 ms | about 2,500× faster |
| Q4 revenue, factor 12 | 8.4 s | 2.5 ms | about 3,400× faster |

### The simpler alternative: indexes alone

The team's other proposal was to add indexes to the clinical database. It was tested without touching the clinical schema: the eight clinical tables were copied into a separate schema, given the indexes a database administrator would add on every join column (`alternative/indexes_only.sql`), and the same as-is questions were timed against the copy, in the same way.

| Question | Clinical as-is | Clinical + indexes only | Reporting layer | Target met with indexes only? |
|---|---|---|---|---|
| Q1, factor 4 | 1.3 s | 1.6 s | 2.0 ms | No (target 100 ms) |
| Q1, factor 12 | 5.8 s | 5.8 s | 3.9 ms | No |
| Q2, factor 4 | 5.3 s | 2.8 s | 1.1 ms | |
| Q2, factor 12 | 27.0 s | 8.9 s (p95 10.2 s) | 1.8 ms | No (target 2 s at p95) |
| Q3, factor 4 | 1.3 s | 1.2 s | 217 ms | |
| Q3, factor 12 | 7.0 s | 4.2 s (p95 4.5 s) | 1.27 s | No |
| Q3b, factor 4 | 964 ms | 524 ms | 99 ms | |
| Q3b, factor 12 | 4.7 s | 1.9 s (p95 2.7 s) | 565 ms | No |
| Q4, factor 4 | 3.3 s | 1.8 s | 1.3 ms | |
| Q4, factor 12 | 8.4 s | 4.7 s (p95 5.5 s) | 2.5 ms | No |

Indexes alone made questions 2 to 4 about 1.7 to 3 times faster at factor 12 and left question 1 unchanged, but none of the four meets the target at three times today's volume. An index helps find a few rows quickly; these reports read and add up every row, so most of the work remains. Indexes on the clinical database would also add work to every write the bedside systems make, the risk the database administrator is guarding against. The reporting layer is 1,500 to 5,000 times faster than indexes alone for questions 1, 2 and 4 at factor 12, and three times faster for question 3.

**What changed, in plain terms.** Against the clinical schema, every question read every visit, diagnosis or bill, matched them up, and added them up, every time it was asked, on a server that had to spill work to disk because the data no longer fitted in memory. The reporting layer does that work once, during the nightly refresh, and stores the answers. Questions 1, 2 and 4 now read a few hundred finished rows, which takes milliseconds whatever the data size. Question 3 still counts across every visit, because it is kept flexible enough to be sliced by month, provider or definition (ADR-003). The slow part, checking whether each patient came back within 30 days, is done in advance. That is why it improved less, and why it is the one to watch as the data grows.

## Caveats

- **Laptop, not a dedicated server.** Other programs shared the machine. Some runs were noisy: two warm runs of the clinical question 2 at factor 12 took about 55 s against about 26 s for the others. The median is used for that reason.
- **Timing sessions disagree.** An earlier session measured the clinical question 2 at factor 4 at 3.2 s; the session used here measured 5.3 s. The before and after figures come from one session; the indexes-only figures from a second session the same day, on the same laptop. Comparisons within a table are fair; the absolute numbers would differ on other hardware, and the gain from indexes may be partly overstated or understated by the noise between sessions.
- **"Cold" is partly warm.** Restarting the database empties its own cache, but the operating system may still hold recently read files in memory, so the cold runs are likely faster than a true first read after a reboot.
- **Question 3 grows faster than the data.** From factor 4 to factor 12 its median grew about six times while the data grew three times, as the visit table stopped fitting in the 1 GB server's memory. At 20% growth a year, factor 12 is roughly six years ahead; well beyond that, question 3 would need its own summary table.
- **The refresh was timed on the sample only.** Every refresh now records its own duration (`reporting.refresh_log`): 23.2 seconds for the sample on the lab server. It was tested for correctness: two runs give identical rows, a department change creates a new provider version, a second refresh started during a running one stops without changes, and a refresh that fails or does not reconcile undoes everything. Its duration at production volume should be read from the log after the first nights, before the refresh time is fixed.
- **Ten times today's volume was not tested.**
