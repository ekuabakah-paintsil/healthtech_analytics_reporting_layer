# run_index_test.ps1: times the "just add indexes" alternative at each scale factor.
# For each factor: generate and load the data, copy the clinical tables into clinical_indexed
# with indexes added, then time the as-is questions against that copy. The clinical schema
# itself is never changed. Finishes by reloading the unscaled sample and the reporting layer.
#
# Run from the project folder, with Docker running:
#   powershell -ExecutionPolicy Bypass -File timing\run_index_test.ps1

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
    Step "Generate scaled data, factor $f"     { python scale_up.py --factor $f }
    Step "Recreate the clinical schema"        { docker @psql -f schema.sql }
    Step "Load factor $f"                      { docker @psql -f load_scaled.sql }
    Step "Copy clinical tables, add indexes"   { docker @psql -f alternative/indexes_only.sql }
    Step "Time questions on the indexed copy"  { python timing/time_questions.py questions clinical_indexed }
}

Step "Remove the indexed copy"                 { docker @psql -c "DROP SCHEMA IF EXISTS clinical_indexed CASCADE;" }
Step "Recreate the clinical schema"            { docker @psql -f schema.sql }
Step "Reload the unscaled sample"              { docker @psql -f load.sql }
Step "Create the reporting schema"             { docker @psql -f ddl/run_ddl.sql }
Step "Fill the reporting layer"                { docker @psql -f load/run_load.sql }

$minutes = [math]::Round(((Get-Date) - $start).TotalMinutes, 1)
Write-Host ""
Write-Host "Done in $minutes minutes. New rows end in _clinical_indexed in results\timings\timing_summary.csv" -ForegroundColor Green
