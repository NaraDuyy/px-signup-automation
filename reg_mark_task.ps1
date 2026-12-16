$act = New-ScheduledTaskAction -Execute 'C:\Users\ADMIN\AppData\Local\Programs\Python\Python313\python.exe' -Argument '"C:\Users\ADMIN\Desktop\roblox-account-checker\auto_mark_solved.py"'
$tr = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 3650)
Register-ScheduledTask -TaskName 'autojoin-auto-mark' -Action $act -Trigger $tr -Force | Out-Null
$t = Get-ScheduledTask -TaskName 'autojoin-auto-mark'
('state: ' + $t.State + ' | next: ' + $t.NextRunTime) | Out-File C:\Users\ADMIN\Desktop\roblox-account-checker\mark_task.txt -Encoding ascii
