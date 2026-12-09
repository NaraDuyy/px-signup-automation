$ErrorActionPreference = 'SilentlyContinue'
$log = 'C:\px-signup\fix9.txt'
$lines = @()
$tasks = @(Get-ScheduledTask | Where-Object { ($_.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -match 'cdp_loop' })
$lines += "tasks_matching=" + $tasks.Count
foreach ($t in $tasks) {
    $lines += "  task=" + $t.TaskName + " state=" + $t.State
    Disable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath | Out-Null
}
$old = 28784
$kids = @(Get-CimInstance Win32_Process | Where-Object { $_.ParentProcessId -eq $old })
$lines += "old_children=" + $kids.Count
foreach ($k in $kids) {
    $gk = @(Get-CimInstance Win32_Process | Where-Object { $_.ParentProcessId -eq $k.ProcessId })
    foreach ($g in $gk) { Stop-Process -Id $g.ProcessId -Force }
    Stop-Process -Id $k.ProcessId -Force
}
Stop-Process -Id $old -Force
Stop-Process -Id 47740 -Force
Start-Sleep -Seconds 6
$all = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'")
$run = @($all | Where-Object { $_.CommandLine -match 'run_cdp_live\.py' })
$lines += "launchers_after=" + $run.Count
$lines += ($run | ForEach-Object { "  pid=" + $_.ProcessId + " " + $_.CommandLine })
$lines += "wv_after=" + @(Get-Process msedgewebview2).Count
$lines | Out-File $log -Encoding ascii
