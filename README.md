# HealthTech Analytics: Reporting Layer (DE04)

Author: Ekua Micah Abakah-Paintsil

A reporting layer for HealthTech Analytics' clinical extract, built beside the clinical
schema on PostgreSQL 16. The clinical data is never modified. The extract is synthetic but is
treated as real patient data: the CSVs are not in this repository (see Setup, step 1).

## Where to find each deliverable

| Deliverable | Files |
|---|---|
| 1. Written diagnosis | `questions/` (the four questions against the clinical schema), `data_findings.md`, `profiling/`, `schema_diagnosis/`, `results/` |
| 2. Reporting layer | `erd/` (source and design diagrams, `.drawio` sources and `.png` images), `ddl/`, `load/`, `reporting_questions/`, `measurement_report.md`, `timing/` |
| 3. Decision notes | `decisions/ADR-001` to `ADR-006`, `decisions/nosql_memo.md` |
| 4. Memo to Dr Mensah | `client_memo.md` |
| Alternative tested | `alternative/indexes_only.sql`, `timing/run_index_test.ps1` (indexes alone, on a copy of the clinical tables) |
| 5. Improvement | `improvement.md`, `improvement/check_refresh.sql` (with `ddl/09_refresh_log.sql`, `load/10_refresh_log.sql`) |

![Source system ERD](erd/source_system_erd.png)
![Reporting layer ERD](erd/reporting_layer_erd.png)

## The server

`docker-compose.yml` starts one PostgreSQL 16.15 container with deliberately small hardware:

| Setting | Value |
|---|---|
| CPUs | 1 |
| Memory | 1 GB |
| `shared_buffers` | 128MB |
| Everything else | PostgreSQL defaults |

These limits are part of the exercise. Any change to them is recorded and defended in an ADR.

## Prerequisites

- Docker Desktop (Windows/macOS) or Docker Engine (Linux). On Windows, WSL2.
- Python 3.9+, for `scale_up.py` only (standard library, nothing to install).

## Setup

1. Copy the eight clinical CSVs from the lab resources (M04_Resources) into a `data/` folder
   in the project. They are not published here; `.gitignore` keeps them out.

2. Create your environment file and set a password:

   ```bash
   cp .env.example .env        # Windows PowerShell: copy .env.example .env
   ```

   Edit `.env` and set `POSTGRES_PASSWORD`. If port 5432 is taken, change `POSTGRES_PORT`.

3. Create the folders the container writes results into. Do this before starting the server,
   so they are mounted:

   ```powershell
   mkdir results, results\profiling, results\questions, results\reporting_questions, schema_diagnosis_results -Force
   ```

4. Start the server and wait until it reports `healthy`:

   ```bash
   docker compose up -d
   docker compose ps
   ```

5. Create the clinical schema and load the sample extract:

   ```bash
   docker compose exec db psql -U healthtech -d healthtech -f schema.sql
   docker compose exec db psql -U healthtech -d healthtech -f load.sql
   ```

   The project folder is mounted read-only at `/work` inside the container, and commands run
   from there, so relative paths such as `data/patients.csv` resolve inside the container.

6. Confirm the server matches the spec:

   ```bash
   docker compose exec db psql -U healthtech -d healthtech -c "SELECT version();"
   docker compose exec db psql -U healthtech -d healthtech -c "SHOW shared_buffers;"
   ```

## Row counts (sample extract)

Recorded after the first load:

| Table | Rows |
|---|---|
| specialties | 12 |
| departments | 33 |
| providers | 318 |
| patients | 40,520 |
| encounters | 138,688 |
| diagnoses | 255,612 |
| procedures | 126,377 |
| billing | 136,612 |

## Scaled data

`scale_up.py` grows the sample to a size where a slow design shows. It copies the sample
`--factor` times: copy 0 is the sample unchanged, and every other copy clones patients,
encounters, diagnoses, procedures and billing under new IDs. Specialties, departments and
providers are not cloned, because a network does not gain providers by seeing more visits.

Every value except the offset IDs is kept exactly, so every data problem in the sample
(broken references, empty fields, inconsistent codes) appears in each copy, and every ratio
between tables stays the same. Patients are cloned rather than given extra visits, so
readmission patterns are not distorted.

| Factor | Encounters | Patients | Use |
|---|---|---|---|
| 1 | 138,688 | 40,520 | Data-quality checks |
| 4 (default) | 554,752 | 162,080 | Timings at today's scale (production is about 500k encounters) |
| 12 | 1,664,256 | 486,240 | Timings at 3× the default |

Because copies are clones, each patient appears `factor` times under different IDs. Run
data-quality checks (for example duplicate patients) on the unscaled sample, and use the
scaled data for timings.

### Generate and load

```bash
python scale_up.py --factor 4          # writes data/scaled/ and load_scaled.sql
docker compose exec db psql -U healthtech -d healthtech -v ON_ERROR_STOP=1 -f schema.sql
docker compose exec db psql -U healthtech -d healthtech -v ON_ERROR_STOP=1 -f load_scaled.sql
```

`schema.sql` drops and recreates the `clinical` schema, so the load replaces whatever was
there. Rebuild the reporting layer after every reload. Repeat with `--factor 12` for the
3× timings.

Every timing in this project is reported with its scale factor, as the median of several warm
runs plus one cold run.

## The reporting layer

Everything lives in the `reporting` schema; the `clinical` schema is only read.

```bash
# Once: create the reporting schema (drops and recreates it)
docker compose exec db psql -U healthtech -d healthtech -f ddl/run_ddl.sql

# Every night: refresh it from the clinical schema
docker compose exec db psql -U healthtech -d healthtech -f load/run_load.sql

# Every morning: did it work?
docker compose exec db psql -U healthtech -d healthtech -f improvement/check_refresh.sql
```

## Refresh schedule

| | |
|---|---|
| **When** | Every night at 02:00 (proposed; to be confirmed with the database administrator), when bedside activity is lowest. The refresh only reads the clinical schema, but it reads all of it. |
| **How** | A scheduled task on the database server (Windows Task Scheduler or cron) runs `load/run_load.sql` with psql. |
| **How long** | Recorded in `reporting.refresh_log` on every run (23.2 seconds for the sample on the lab server). |
| **What it does** | Upserts the dimensions, records provider department changes (Type 2), reloads the facts, bridges and summary tables, then checks the totals against the clinical schema. |
| **If it fails** | Everything runs in one transaction, so a failure undoes the whole refresh and the reports keep yesterday's figures. A refresh whose totals do not match the clinical schema is refused the same way. The transaction runs at Repeatable Read, so every step reads the clinical data as it was at one instant, even while the hospital keeps writing. |
| **If two start at once** | The second finds the lock (`pg_try_advisory_xact_lock`) taken and stops without changes. |
| **How to know it worked** | `improvement/check_refresh.sql` prints OK, STALE (last good refresh over 26 hours old) or NEVER. |
| **How to recover** | Fix the cause and run `load/run_load.sql` again. It is safe to run any number of times: a second run produces the same rows. |
| **Who** | One named owner on Dr Mensah's team checks the morning status (client memo, recommendation 4). |

## Running the analysis

Every query writes its result to a CSV, so the results in `results/` (profiling in
`results/profiling/`, answers in `results/questions/` and `results/reporting_questions/`) and
`schema_diagnosis_results/` can be read without running anything. To reproduce them on the
unscaled sample:

```powershell
# Data profiling, all 18 checks
docker compose exec db psql -U healthtech -d healthtech -f profiling/run_all.sql
# Schema diagnosis
docker compose exec db psql -U healthtech -d healthtech -f schema_diagnosis/run_all.sql
# The four questions, against the clinical schema, then against the reporting layer
Get-ChildItem questions\*.sql | ForEach-Object { docker compose exec -T db psql -U healthtech -d healthtech -o /dev/null -f "questions/$($_.Name)" }
Get-ChildItem reporting_questions\*.sql | ForEach-Object { docker compose exec -T db psql -U healthtech -d healthtech -o /dev/null -f "reporting_questions/$($_.Name)" }
```

## Timing

`timing/run_timings.ps1` loads factor 4 and factor 12, builds the reporting layer, and times
both sets of questions (1 cold + 5 warm runs, warm median reported). Results are in
`results/timings/`; the write-up is `measurement_report.md`.

```powershell
powershell -ExecutionPolicy Bypass -File timing\run_timings.ps1
```

The indexes-only alternative is timed the same way, on a copy of the clinical tables, by
`timing\run_index_test.ps1`. Each takes from about 15 minutes to over an hour on a laptop, and finishes
by reloading the unscaled sample and the reporting layer.

## Useful commands

```bash
# Open a psql session
docker compose exec db psql -U healthtech -d healthtech

# Stop the server (data is kept)
docker compose down

# Stop and delete all data, for a fresh load
docker compose down -v
```
