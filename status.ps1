Get-Process dnplayer, LdVBoxHeadless, Ld9BoxHeadless, dnconsole -ErrorAction SilentlyContinue | Group-Object ProcessName | ForEach-Object { "$($_.Name) x$($_.Count)" }
"--- cpu ---"
Get-CimInstance Win32_Processor | ForEach-Object { "load=$($_.LoadPercentage)" }
$os = Get-CimInstance Win32_OperatingSystem
"memfree_gb=" + [math]::Round($os.FreePhysicalMemory / 1MB, 1)
"--- adb ports ---"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | ForEach-Object { "port " + $_.LocalPort }
"--- list2 ---"
& C:\LDPlayer\LDPlayer9\ldconsole.exe list2
