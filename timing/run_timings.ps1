# run_timings.ps1: times every question at each scale factor, automatically.
# For each factor: load the scaled data, build the reporting layer, then time both sets of
# questions (clinical = before, reporting = after). Whatever happens, it finishes by restoring
# the unscaled sample and the reporting layer (Restore-Sample, in a finally block).
# Each factor's duration is appended to results/timings/run_durations.csv.
#
# Run from the project folder, with Docker running (Windows PowerShell, or pwsh on Linux/macOS):
#   powershell -ExecutionPolicy Bypass -File timing\run_timings.ps1
#   powershell -ExecutionPolicy Bypass -File timing\run_timings.ps1 -Factors 4

param(
    [int[]]$Factors = @(4, 12)    # scale factors to time (default and 3x default)
)

. "$PSScriptRoot\common.ps1"      # shared stages: Invoke-Step, Import-ScaledClinical, Build-ReportingLayer, Restore-Sample

# Stage: time the as-is questions and the reporting-layer questions.
function Measure-Questions {
    Invoke-Step "Time questions on clinical"  { python timing/time_questions.py }
    Invoke-Step "Time questions on reporting" { python timing/time_questions.py reporting_questions }
}

$start = Get-Date
try {
    foreach ($f in $Factors) {
        $factorStart = Get-Date
        Import-ScaledClinical $f
        Build-ReportingLayer
        Measure-Questions
        Save-Duration "run_timings" "factor $f" $factorStart
    }
}
finally {
    Restore-Sample
    Save-Duration "run_timings" "whole run" $start
}
Write-Host ""
Write-Host "Done. Results: results\timings\timing_summary.csv" -ForegroundColor Green
