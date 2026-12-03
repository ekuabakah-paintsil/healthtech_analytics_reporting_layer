# run_timings.ps1: times every question at each scale factor, automatically.
# For each factor: generate the scaled CSVs, reload the clinical schema, load the data,
# build and fill the reporting layer, then time both sets of questions (clinical = before,
# reporting = after). Finishes by reloading the unscaled sample and refreshing the layer.
#
# Run from the project folder, with Docker running:
#   powershell -ExecutionPolicy Bypass -File timing\run_timings.ps1
#   powershell -ExecutionPolicy Bypass -File timing\run_timings.ps1 -Factors 4

param(
    [int[]]$Factors = @(4, 12)    # scale factors to time (default and 3x default)
)

$psql = @("compose", "exec", "-T", "db", "psql", "-U", "healthtech", "-d", "healthtech", "-v", "ON_ERROR_STOP=1")

# Run one step; stop the whole script if it fails.
function Step($description, [scriptblock]$command) {
    Write-Host ""
    Write-Host "== $description  ($(Get-Date -Format 'HH:mm:ss'))" -ForegroundColor Cyan
    & $command
    if ($LASTEXITCODE -ne 0) { throw "Step failed: $description" }
}

$start = Get-Date
foreach ($f in $Factors) {
    Step "Generate scaled data, factor $f"  { python scale_up.py --factor $f }
    Step "Recreate the clinical schema"     { docker @psql -f schema.sql }
    Step "Load factor $f"                   { docker @psql -f load_scaled.sql }
    Step "Create the reporting schema"      { docker @psql -f ddl/run_ddl.sql }
    Step "Fill the reporting layer"         { docker @psql -f load/run_load.sql }
    Step "Time questions on clinical"       { python timing/time_questions.py }
    Step "Time questions on reporting"      { python timing/time_questions.py reporting_questions }
}

Step "Recreate the clinical schema"         { docker @psql -f schema.sql }
Step "Reload the unscaled sample"           { docker @psql -f load.sql }
Step "Create the reporting schema"          { docker @psql -f ddl/run_ddl.sql }
Step "Fill the reporting layer"             { docker @psql -f load/run_load.sql }

$minutes = [math]::Round(((Get-Date) - $start).TotalMinutes, 1)
Write-Host ""
Write-Host "Done in $minutes minutes. Results: results\timings\timing_summary.csv" -ForegroundColor Green
