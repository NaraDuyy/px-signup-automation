$pat = 'run_cdp_live|webview2_host|stealth_driver'
$py = Get-CimInstance Win32_Process -Filter "Name='python.exe'"
$r = $py | Where-Object { $_.CommandLine -match $pat }
"fleet_python=" + @($r).Count
foreach ($p in $r) {
    "  pid=" + $p.ProcessId + " sess=" + $p.SessionId + " " + $p.CommandLine.Substring(0, [Math]::Min(70, $p.CommandLine.Length))
}
"wv2:"
Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Group-Object SessionId | ForEach-Object { "  sess=" + $_.Name + " n=" + $_.Count }
"task px_s1:"
& schtasks.exe /query /tn px_s1 /fo list 2>$null | Select-String -Pattern "Status|Last Run|Next Run|Task To Run" | ForEach-Object { "  " + $_.Line.Trim() }
