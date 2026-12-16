$ErrorActionPreference = 'Stop'
$act = New-ScheduledTaskAction -Execute 'C:\Program Files\Python313\python.exe' -Argument 'C:\px-signup\pool_refill.py'
$tr = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 30) -RepetitionDuration (New-TimeSpan -Days 3650)
Register-ScheduledTask -TaskName 'vpn-pool-refill' -Action $act -Trigger $tr -Force | Out-Null
'task registered' | Out-File C:\px-signup\pool_task.txt -Encoding ascii
& 'C:\Program Files\Python313\python.exe' C:\px-signup\pool_refill.py
Get-Content C:\px-signup\vpn\pool_refill.log -Tail 3 | Out-File C:\px-signup\pool_task.txt -Append -Encoding ascii
('manifest lines: ' + (Get-Content C:\px-signup\vpn\pool\manifest.txt).Count) | Out-File C:\px-signup\pool_task.txt -Append -Encoding ascii
