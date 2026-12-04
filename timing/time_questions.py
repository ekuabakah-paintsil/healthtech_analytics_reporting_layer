# time_questions.py: times every question query the way the course asks (topic 10).
# For each .sql file in a folder (questions/ unless another is named): restart the database so run 1 is COLD, run the query
# 1 + WARM_RUNS times with the rows thrown away, and read the "Time: 12.3 ms" lines psql prints.
# Saves every run, a summary and each query plan in results/timings/.
# Run from the project folder, with the data loaded:
#   python timing/time_questions.py                       (times questions/, the clinical schema)
#   python timing/time_questions.py reporting_questions   (times the reporting layer)
#   python timing/time_questions.py questions clinical_indexed   (as-is questions, indexed copy)

# csv: write CSV files | math: round up | re: find "Time: 12.3 ms" | statistics: median
# subprocess: run docker and psql | sys: read folder and schema | time: pause | Path: files
import csv, math, re, statistics, subprocess, sys, time
from pathlib import Path

WARM_RUNS = 5                                  # warm runs per question (plus 1 cold run)
SAMPLE_ENCOUNTERS = 138688                     # encounters in the unscaled sample = factor 1
PSQL = ["docker", "compose", "exec", "-T", "db", "psql", "-q"]  # user and database come from docker-compose.yml
FOLDER = sys.argv[1] if len(sys.argv) > 1 else "questions"  # which question files to time
SCHEMA = sys.argv[2] if len(sys.argv) > 2 else "clinical"   # which schema the as-is questions read
LABEL = "" if SCHEMA == "clinical" else "_" + SCHEMA          # e.g. q1_specialty_volume_by_month_clinical_indexed
OUT = Path("results/timings")                  # where the results go
(OUT / "plans").mkdir(parents=True, exist_ok=True)  # create the folders if they are missing

def run_sql(sql):                              # send SQL to psql in the container, return its output
    return subprocess.run(PSQL, input=sql, capture_output=True, text=True, check=True).stdout

def restart_database():                        # empty PostgreSQL's cache, wait until it is ready
    subprocess.run(["docker", "compose", "restart", "db"], check=True)
    while subprocess.run(["docker", "compose", "exec", "-T", "db", "pg_isready"]).returncode != 0:
        time.sleep(1)                          # not ready yet: wait a second and ask again

def add_row(path, header, row):                # append one row to a CSV, header first if new
    is_new = not path.exists()
    with open(path, "a", newline="") as f:
        if is_new:
            csv.writer(f).writerow(header)
        csv.writer(f).writerow(row)
encounters = int(run_sql("SELECT count(*) FROM clinical.encounters;").split()[2])  # rows loaded
factor = round(encounters / SAMPLE_ENCOUNTERS, 1)                                 # as a scale factor
print(f"Scale factor {factor} ({encounters} encounters)")
questions = [p for p in sorted(Path(FOLDER).glob("*.sql")) if p.name != "run_all.sql"]  # not the runner
for sql_file in questions:
    lines = sql_file.read_text().splitlines()
    query = "\n".join(l for l in lines if not l.startswith(("\\", "SET")))  # keep only the SQL
    restart_database()                                                     # so the next run is cold
    script = f"SET search_path TO {SCHEMA};\n\\timing on\n\\o /dev/null\n"  # time it, discard the rows
    output = run_sql(script + (query + "\n") * (1 + WARM_RUNS))           # 1 cold + 5 warm runs
    times = [float(t) for t in re.findall(r"Time: ([\d.]+) ms", output)]  # the measured times
    cold, warm = times[0], sorted(times[1:])                              # first run is the cold one
    median = statistics.median(warm)                                      # middle warm run
    p95 = warm[math.ceil(0.95 * len(warm)) - 1]                           # 95% of warm runs are this or faster
    worst = max(times)                                                    # slowest run of all
    for i, ms in enumerate(times):                                        # every run, one row each
        add_row(OUT / "timing_runs.csv", ["question", "scale_factor", "run", "cold_or_warm", "ms"],
                [sql_file.stem + LABEL, factor, i, "cold" if i == 0 else "warm", ms])
    add_row(OUT / "timing_summary.csv",                                   # one row per question
            ["question", "scale_factor", "encounters", "runs", "cold_ms", "median_ms", "p95_ms", "worst_ms"],
            [sql_file.stem + LABEL, factor, encounters, len(times), cold, median, p95, worst])
    plan = run_sql(f"SET search_path TO {SCHEMA};\nEXPLAIN (ANALYZE, BUFFERS)\n" + query)  # what was run
    (OUT / "plans" / f"{sql_file.stem}{LABEL}_factor{factor}.txt").write_text(plan)
    print(f"{sql_file.stem}{LABEL}: cold {cold:.0f} ms, median {median:.0f} ms, worst {worst:.0f} ms")
