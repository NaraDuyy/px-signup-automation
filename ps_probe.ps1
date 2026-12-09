$procs = Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
    Select-Object ProcessId, @{n='cmd';e={ if ($_.CommandLine) { $_.CommandLine.Substring(0, [Math]::Min(90, $_.CommandLine.Length)) } }}
Write-Output ("python_procs=" + @($procs).Count)
$procs | ForEach-Object { Write-Output ("  " + $_.ProcessId + " " + $_.cmd) }
$tasks = Get-ScheduledTask | Where-Object { $_.TaskName -match 'cdp|px' -or $_.TaskPath -match 'px' } |
    Select-Object TaskName, State
Write-Output ("tasks=" + @($tasks).Count)
$tasks | ForEach-Object { Write-Output ("  " + $_.TaskName + " " + $_.State) }
