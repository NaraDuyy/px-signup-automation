Get-ScheduledTask -TaskName 'px_cycle' -ErrorAction SilentlyContinue | ForEach-Object {
    "name=" + $_.TaskName + " state=" + $_.State
    "principal_user=" + $_.Principal.UserId + " logon=" + $_.Principal.LogonType + " runlevel=" + $_.Principal.RunLevel
    $_.Actions | ForEach-Object { "action=" + $_.Execute + " args=" + $_.Arguments }
    $_.Triggers | ForEach-Object { "trigger=" + $_.CimClass.CimClassName }
}
"--- vbs ---"
if (Test-Path 'C:\px-signup\px_cycle.vbs') { Get-Content 'C:\px-signup\px_cycle.vbs' }
