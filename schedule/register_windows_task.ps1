# register_windows_task.ps1: installs the nightly refresh as a Windows scheduled task.
# Runs schedule\nightly_refresh.ps1 every day at 02:00 (the proposed time; confirm it with
# the database administrator and change -At below if needed). Run once, from the project folder:
#   powershell -ExecutionPolicy Bypass -File schedule\register_windows_task.ps1
# To remove it later:  Unregister-ScheduledTask -TaskName "HealthTech reporting refresh"

$job = Join-Path $PSScriptRoot "nightly_refresh.ps1"

$action  = New-ScheduledTaskAction -Execute "powershell.exe" `
             -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$job`""
$trigger = New-ScheduledTaskTrigger -Daily -At "02:00"
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable `
             -ExecutionTimeLimit (New-TimeSpan -Hours 2)    # stop a refresh that hangs

Register-ScheduledTask -TaskName "HealthTech reporting refresh" `
    -Description "Nightly refresh of the HealthTech reporting layer (see README, Refresh schedule)" `
    -Action $action -Trigger $trigger -Settings $settings -Force

Write-Host "Registered. Check it with: Get-ScheduledTask -TaskName 'HealthTech reporting refresh'"
