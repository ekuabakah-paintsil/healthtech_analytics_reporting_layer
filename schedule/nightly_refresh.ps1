# nightly_refresh.ps1: the job the schedule runs (Windows). Refreshes the reporting layer,
# then runs the morning check, and appends everything psql prints to logs\refresh_<date>.log.
# Exits with 1 if the refresh failed, so Task Scheduler shows the run as failed.
# Registered by register_windows_task.ps1; can also be run by hand from any folder:
#   powershell -ExecutionPolicy Bypass -File schedule\nightly_refresh.ps1

Set-Location (Split-Path $PSScriptRoot -Parent)              # the project folder
New-Item -ItemType Directory -Force logs | Out-Null           # logs\ is ignored by git
$log = "logs\refresh_$(Get-Date -Format yyyy-MM-dd).log"     # one log file per day

"=== Refresh started $(Get-Date -Format s)" | Out-File $log -Append -Encoding utf8
docker compose exec -T db psql -v ON_ERROR_STOP=1 -f load/run_load.sql *>> $log
$refreshFailed = ($LASTEXITCODE -ne 0)                        # psql exits non-zero on any error
docker compose exec -T db psql -f improvement/check_refresh.sql *>> $log   # OK / STALE / NEVER
"=== Refresh finished $(Get-Date -Format s), failed: $refreshFailed" | Out-File $log -Append -Encoding utf8

if ($refreshFailed) { exit 1 }                                # visible as a failed run
