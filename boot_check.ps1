param([int]$Idx = 2, [int]$Wait = 90)
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
& $ld launch --index $Idx
Start-Sleep -Seconds $Wait
"--- box ---"
Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue | ForEach-Object { $cl = $_.CommandLine; "pid=$($_.ProcessId) " + $cl.Substring(0, [Math]::Min(170, $cl.Length)) }
"--- ports ---"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | ForEach-Object { "port " + $_.LocalPort }
"--- cpu ---"
Get-CimInstance Win32_Processor | ForEach-Object { "load=$($_.LoadPercentage)" }
