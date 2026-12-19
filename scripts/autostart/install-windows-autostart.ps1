param(
  [Parameter(Mandatory=$true)]
  [string]$ExePath
)
$resolved = (Resolve-Path $ExePath).Path
$action = New-ScheduledTaskAction -Execute $resolved
$trigger = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName "ORCA PC Agent" -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description "Starts ORCA PC Agent at user sign-in" -Force | Out-Null
Write-Host "ORCA autostart installed for the current Windows user."
