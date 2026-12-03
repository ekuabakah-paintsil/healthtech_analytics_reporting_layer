#!/usr/bin/env python3
"""
scale_up.py - grow the HealthTech clinical extract to a size where a slow design shows.

Author: Ekua Micah Abakah-Paintsil

How it scales
-------------
The sample is copied FACTOR times. Copy 0 is the sample exactly as shipped. Every other
copy is a clone of the patient side of the data with new IDs:

  * patients, encounters, diagnoses, procedures and billing are cloned. Each copy adds a
    fixed offset to its own ID column and to the columns that point at a cloned table
    (encounters.patient_id; diagnoses/procedures/billing.encounter_id).
  * specialties, departments and providers are NOT cloned. A hospital network does not gain
    specialties or providers because it sees more visits, so these stay at sample size and
    every copy points at the same reference rows.

Why clone patients instead of adding visits to the existing 40,520 patients: piling extra
visits onto the same people on the same dates would invent readmissions and change every
per-patient pattern. Cloning keeps each copy's patient histories, readmission chains and
ratios exactly as they are in the sample.

What is preserved in every copy
-------------------------------
  * Every value outside the offset ID columns, byte for byte: free-text codes, spellings,
    stray spaces, empty (NULL) fields, dates.
  * Every broken reference stays broken. An encounter whose patient_id matches no patient
    gets the same offset as the patients table, so it still matches nothing. Provider and
    department references are not offset, so orphans there stay orphans too.
  * The ratios between tables (diagnoses per encounter, bills per encounter, and so on).

Known side effect
-----------------
Copies are clones, so the scaled data contains each patient FACTOR times under different
IDs (same name, date of birth and history). Run data-quality checks, such as duplicate
patients, on the unscaled sample (factor 1). Use the scaled data for timings.

Usage
-----
    python scale_up.py                 # default factor (4), writes data/scaled/
    python scale_up.py --factor 12     # three times the default
    python scale_up.py --factor 1      # copy of the sample, useful as a sanity check

Then load it (see README.md): run schema.sql, then load_scaled.sql, which this script writes.

Standard library only; no pandas needed.
"""

import argparse
import csv
import math
import sys
import time
from pathlib import Path

DEFAULT_FACTOR = 4  # ~555k encounters, close to production's ~500k

# Tables that are cloned, and which columns get the per-copy offset in each.
CLONED = {
    "patients":   ["patient_id"],
    "encounters": ["encounter_id", "patient_id"],
    "diagnoses":  ["diagnosis_id", "encounter_id"],
    "procedures": ["procedure_id", "encounter_id"],
    "billing":    ["billing_id", "encounter_id"],
}

# Reference tables, copied once, unchanged.
REFERENCE = ["specialties", "departments", "providers"]

INT_MAX = 2_147_483_647  # PostgreSQL integer


def read_rows(path):
    with open(path, newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        header = next(reader)
        for row in reader:
            yield header, row


def max_offset_value(src):
    """Largest value found in any column that will be offset, across all cloned tables."""
    biggest = 0
    for table, cols in CLONED.items():
        path = src / f"{table}.csv"
        with open(path, newline="", encoding="utf-8") as f:
            reader = csv.reader(f)
            header = next(reader)
            idx = [header.index(c) for c in cols]
            for row in reader:
                for i in idx:
                    v = row[i].strip()
                    if v:
                        biggest = max(biggest, int(v))
    return biggest


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--factor", type=int, default=DEFAULT_FACTOR, help=f"copies of the sample (default {DEFAULT_FACTOR})")
    ap.add_argument("--src", default="data", help="folder with the sample CSVs (default: data)")
    ap.add_argument("--out", default="data/scaled", help="output folder (default: data/scaled)")
    args = ap.parse_args()

    if args.factor < 1:
        sys.exit("--factor must be 1 or more")

    src, out = Path(args.src), Path(args.out)
    for t in list(CLONED) + REFERENCE:
        if not (src / f"{t}.csv").exists():
            sys.exit(f"Missing {src / (t + '.csv')}")
    if out.resolve() == src.resolve():
        sys.exit("--out must be a different folder from --src")
    out.mkdir(parents=True, exist_ok=True)

    # Offset = next power of ten above the largest ID-like value, so no copy's range can
    # overlap another's, including the broken references.
    biggest = max_offset_value(src)
    offset = 10 ** math.ceil(math.log10(biggest + 1))
    top = biggest + (args.factor - 1) * offset
    if top > INT_MAX:
        sys.exit(f"Factor {args.factor} would create IDs up to {top:,}, over PostgreSQL's integer limit.")

    print(f"Factor {args.factor}, ID offset per copy {offset:,}")
    started = time.time()

    for t in REFERENCE:
        rows = 0
        with open(src / f"{t}.csv", newline="", encoding="utf-8") as fin, \
             open(out / f"{t}.csv", "w", newline="", encoding="utf-8") as fout:
            w = csv.writer(fout, lineterminator="\n")
            for row in csv.reader(fin):
                w.writerow(row)
                rows += 1
        print(f"  {t:<12} {rows - 1:>12,} rows (reference, not cloned)")

    for t, cols in CLONED.items():
        t0 = time.time()
        with open(src / f"{t}.csv", newline="", encoding="utf-8") as fin:
            reader = csv.reader(fin)
            header = next(reader)
            sample = list(reader)
        idx = [header.index(c) for c in cols]

        with open(out / f"{t}.csv", "w", newline="", encoding="utf-8") as fout:
            w = csv.writer(fout, lineterminator="\n")
            w.writerow(header)
            for copy in range(args.factor):
                if copy == 0:
                    w.writerows(sample)
                    continue
                add = copy * offset
                for row in sample:
                    new = list(row)
                    for i in idx:
                        if new[i].strip():
                            new[i] = str(int(new[i]) + add)
                    w.writerow(new)
        print(f"  {t:<12} {len(sample) * args.factor:>12,} rows  ({time.time() - t0:.1f}s)")

    # A load script pointing at the scaled folder (psql's \copy cannot take a variable path).
    load_src = Path("load.sql")
    if load_src.exists():
        text = load_src.read_text(encoding="utf-8").replace("'data/", f"'{out.as_posix()}/")
        header = f"-- Generated by scale_up.py at factor {args.factor}. Loads {out.as_posix()}/.\n"
        Path("load_scaled.sql").write_text(header + text, encoding="utf-8")
        print("Wrote load_scaled.sql")
    else:
        print("load.sql not found here, so load_scaled.sql was not written.")

    print(f"Done in {time.time() - started:.1f}s. Record: factor {args.factor}.")


if __name__ == "__main__":
    main()
