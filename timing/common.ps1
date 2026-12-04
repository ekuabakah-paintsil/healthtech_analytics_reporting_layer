# common.ps1: the stages shared by run_timings.ps1 and run_index_test.ps1.
# Dot-sourced by both (". $PSScriptRoot\common.ps1"); not meant to be run on its own.
# The database user and name are not repeated here: docker-compose.yml sets PGUSER and
# PGDATABASE inside the container from .env, so psql picks them up.

$Psql = @("compose", "exec", "-T", "db", "psql", "-v", "ON_ERROR_STOP=1")
$DurationsCsv = "results/timings/run_durations.csv"

# Run one named step and stop the script if it fails.
function Invoke-Step($Description, [scriptblock]$Command) {
    Write-Host ""
    Write-Host "== $Description  ($(Get-Date -Format 'HH:mm:ss'))" -ForegroundColor Cyan
    & $Command
    if ($LASTEXITCODE -ne 0) { throw "Step failed: $Description" }
}

# Stage: generate the scaled CSVs and load them into a fresh clinical schema.
function Import-ScaledClinical([int]$Factor) {
    Invoke-Step "Generate scaled data, factor $Factor" { python scale_up.py --factor $Factor }
    Invoke-Step "Recreate the clinical schema"         { docker @Psql -f schema.sql }
    Invoke-Step "Load factor $Factor"                  { docker @Psql -f load_scaled.sql }
}

# Stage: build the reporting layer from whatever the clinical schema holds.
function Build-ReportingLayer {
    Invoke-Step "Create the reporting schema" { docker @Psql -f ddl/run_ddl.sql }
    Invoke-Step "Fill the reporting layer"    { docker @Psql -f load/run_load.sql }
}

# Record how long one stage took, so README timings come from measurements.
function Save-Duration($Script, $Stage, [datetime]$Started) {
    $minutes = [math]::Round(((Get-Date) - $Started).TotalMinutes, 1)
    if (-not (Test-Path $DurationsCsv)) { "script,stage,minutes,finished_at" | Out-File $DurationsCsv -Encoding utf8 }
    "$Script,$Stage,$minutes,$(Get-Date -Format s)" | Out-File $DurationsCsv -Append -Encoding utf8
    Write-Host "   $Stage took $minutes minutes" -ForegroundColor DarkGray
}

# Stage: put the environment back as the README expects it: the unscaled sample, a
# filled reporting layer, no indexed copy and no scaled files. Called from a finally
# block, so it runs even when an earlier stage failed. Each step is attempted on its own.
function Restore-Sample {
    Write-Host ""
    Write-Host "== Restoring the unscaled sample" -ForegroundColor Yellow
    $failed = 0
    docker @Psql -c "DROP SCHEMA IF EXISTS clinical_indexed CASCADE;"; if ($LASTEXITCODE -ne 0) { $failed++ }
    docker @Psql -f schema.sql;        if ($LASTEXITCODE -ne 0) { $failed++ }
    docker @Psql -f load.sql;          if ($LASTEXITCODE -ne 0) { $failed++ }
    docker @Psql -f ddl/run_ddl.sql;   if ($LASTEXITCODE -ne 0) { $failed++ }
    docker @Psql -f load/run_load.sql; if ($LASTEXITCODE -ne 0) { $failed++ }
    Remove-Item -Recurse -Force data/scaled, load_scaled.sql -ErrorAction SilentlyContinue
    if ($failed -gt 0) { Write-Warning "$failed restore step(s) failed; run the Setup steps in the README." }
}
