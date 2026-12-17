# heal_pull.ps1 - keeps capcha_pull.py alive on the desktop (5-min /it task heal_pull).
# Restarts the pull loop if the process is gone or its log has been silent >= 15 min;
# re-runs autojoin-auto-mark if it has not fired in 20 min.
$ErrorActionPreference = 'SilentlyContinue'
$log = 'C:\Users\ADMIN\Desktop\roblox-account-checker\heal_pull.log'
$ts = Get-Date -Format 'MM-dd HH:mm:ss'
$pyexe = 'C:\Users\ADMIN\AppData\Local\Programs\Python\Python313\python.exe'
$script = 'C:\Users\ADMIN\Desktop\roblox-account-checker\capcha_pull.py'
$plog = 'C:\Users\ADMIN\Desktop\roblox-account-checker\capcha_pull.log'

$py = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'capcha_pull\.py' })
$act = ''
if ($py.Count -eq 0) {
  Start-Process -FilePath $pyexe -ArgumentList ('"' + $script + '"') -WindowStyle Hidden
  $act = 'started'
} else {
  $li = Get-Item $plog
  if ($li) {
    $age = [int]((Get-Date) - $li.LastWriteTime).TotalMinutes
    if ($age -ge 15) {
      foreach ($p in $py) { Stop-Process -Id $p.ProcessId -Force }
      Start-Sleep -Seconds 1
      Start-Process -FilePath $pyexe -ArgumentList ('"' + $script + '"') -WindowStyle Hidden
      $act = 'stale' + $age + '->restart'
    }
  }
}

$ti = Get-ScheduledTask -TaskName 'autojoin-auto-mark' | Get-ScheduledTaskInfo
$mage = -1
if ($ti.LastRunTime) { $mage = [int]((Get-Date) - $ti.LastRunTime).TotalMinutes }
$mact = ''
if ($mage -gt 20 -or $mage -lt 0) { schtasks /run /tn autojoin-auto-mark | Out-Null; $mact = '->run' }

($ts + ' pull=' + $py.Count + ' ' + $act + ' markAge=' + $mage + ' rc=' + $ti.LastTaskResult + ' ' + $mact) | Out-File $log -Append -Encoding ascii
