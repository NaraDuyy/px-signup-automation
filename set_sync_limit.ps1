# Cap a stuck drain at 10 minutes. MultipleInstances stays IgnoreNew, so a
# wedged run must be killed by the scheduler or it blocks every later run.
$s = Get-ScheduledTask -TaskName 'px-rental-sync'
"before: limit=" + $s.Settings.ExecutionTimeLimit + " multi=" + $s.Settings.MultipleInstances
$s.Settings.ExecutionTimeLimit = 'PT10M'
Set-ScheduledTask -TaskName 'px-rental-sync' -Settings $s.Settings | Out-Null
$v = Get-ScheduledTask -TaskName 'px-rental-sync'
"after:  limit=" + $v.Settings.ExecutionTimeLimit + " multi=" + $v.Settings.MultipleInstances
