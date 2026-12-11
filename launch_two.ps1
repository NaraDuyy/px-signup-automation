$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
& $ld quit --index 2
Start-Sleep -Seconds 5
$box = Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue
"box_before=" + (($box | Measure-Object).Count)
$box | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 6
"procs_left=" + ((Get-Process dnplayer, Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
& $ld launch --index 3
Start-Sleep -Seconds 90
"--- box now ---"
Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue | ForEach-Object { $cl = $_.CommandLine; "pid=$($_.ProcessId) " + $cl.Substring(0, [Math]::Min(180, $cl.Length)) }
"--- ports ---"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | ForEach-Object { "port " + $_.LocalPort }
"--- isrunning 3 ---"
& $ld isrunning --index 3
