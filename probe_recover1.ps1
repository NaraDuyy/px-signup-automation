$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
"--- state ---"
(& $lc list2) | ForEach-Object { "  " + $_ }
Get-Process Ld9BoxHeadless,dnplayer -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.ProcessName + " " + $_.Id + " start=" + $_.StartTime }
"--- ports ---"
(netstat -ano | Select-String ':5[0-9][0-9][0-9]\s') | Select-Object -First 6 | ForEach-Object { "  " + $_.Line.Trim() }
"--- adb retry ---"
(& $a kill-server) | Out-Null
Start-Sleep -Seconds 3
foreach ($p in 5559, 5557, 5555) {
    & $a connect ("127.0.0.1:" + $p) | Out-Null
    $b = (& $a -s ("127.0.0.1:" + $p) shell getprop sys.boot_completed 2>&1) -join ''
    "  port=$p boot=[" + $b.Trim() + "]"
}
