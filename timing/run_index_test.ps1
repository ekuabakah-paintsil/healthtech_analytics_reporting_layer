# run_index_test.ps1: times the "just add indexes" alternative at each scale factor.
# For each factor: load the scaled data, copy the clinical tables into clinical_indexed with
# indexes added, then time the as-is questions against that copy. The clinical schema itself
# is never changed. Whatever happens, it finishes by dropping the copy and restoring the
# unscaled sample and the reporting layer (Restore-Sample, in a finally block).
# Each factor's duration is appended to results/timings/run_durations.csv.
#
# Run from the project folder, with Docker running (Windows PowerShell, or pwsh on Linux/macOS):
#   powershell -ExecutionPolicy Bypass -File timing\run_index_test.ps1

param(
    [int[]]$Factors = @(4, 12)    # scale factors to time (default and 3x default)
)

. "$PSScriptRoot\common.ps1"      # shared stages: Invoke-Step, Import-ScaledClinical, Restore-Sample

# Stage: copy the clinical tables into clinical_indexed and add the indexes.
function New-IndexedCopy {
    Invoke-Step "Copy clinical tables, add indexes" { docker @Psql -f alternative/indexes_only.sql }
}

# Stage: time the as-is questions against the indexed copy.
function Measure-IndexedQuestions {
    Invoke-Step "Time questions on the indexed copy" { python timing/time_questions.py questions clinical_indexed }
}

$start = Get-Date
try {
    foreach ($f in $Factors) {
        $factorStart = Get-Date
        Import-ScaledClinical $f
        New-IndexedCopy
        Measure-IndexedQuestions
        Save-Duration "run_index_test" "factor $f" $factorStart
    }
}
finally {
    Restore-Sample
    Save-Duration "run_index_test" "whole run" $start
}
Write-Host ""
Write-Host "Done. New rows end in _clinical_indexed in results\timings\timing_summary.csv" -ForegroundColor Green
