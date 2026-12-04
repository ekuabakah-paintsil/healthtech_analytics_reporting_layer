#!/usr/bin/env bash
# nightly_refresh.sh: the job the schedule runs (Linux/macOS). Refreshes the reporting layer,
# then runs the morning check, and appends everything psql prints to logs/refresh_<date>.log.
# Exits with 1 if the refresh failed, so cron's mail or a monitor can see it.
# Installed by the line in schedule/crontab.txt; can also be run by hand:
#   bash schedule/nightly_refresh.sh

export PATH="$PATH:/usr/local/bin:/usr/bin"      # cron starts with a short PATH; docker lives here
cd "$(dirname "$0")/.." || exit 1                  # the project folder
mkdir -p logs                                      # logs/ is ignored by git
log="logs/refresh_$(date +%F).log"                 # one log file per day

echo "=== Refresh started $(date -Iseconds)" >> "$log"
docker compose exec -T db psql -v ON_ERROR_STOP=1 -f load/run_load.sql >> "$log" 2>&1
status=$?                                          # psql exits non-zero on any error
docker compose exec -T db psql -f improvement/check_refresh.sql >> "$log" 2>&1   # OK / STALE / NEVER
echo "=== Refresh finished $(date -Iseconds), exit status $status" >> "$log"

[ "$status" -eq 0 ] || exit 1                      # visible as a failed run
