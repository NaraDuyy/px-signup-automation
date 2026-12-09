$pl = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue
foreach ($p in $pl) {
    "player pid=" + $p.Id + " sess=" + $p.SessionId + " title=[" + $p.MainWindowTitle + "]"
    $kids = Get-CimInstance Win32_Process -Filter ("ParentProcessId=" + $p.Id) -ErrorAction SilentlyContinue
    "direct_children=" + @($kids).Count
    foreach ($k in $kids) {
        "  child " + $k.Name + " pid=" + $k.ProcessId
    }
    foreach ($k in $kids) {
        $gk = Get-CimInstance Win32_Process -Filter ("ParentProcessId=" + $k.ProcessId) -ErrorAction SilentlyContinue
        foreach ($g in $gk) { "    grandchild " + $g.Name + " pid=" + $g.ProcessId }
    }
}
$all = Get-CimInstance Win32_Process -Filter "Name='msedgewebview2.exe'" -ErrorAction SilentlyContinue
"total_wv2=" + @($all).Count
$appwv = $all | Where-Object { $_.CommandLine -match 'WebView2-instances|UniversalApp' }
"appwv=" + @($appwv).Count
foreach ($w in ($appwv | Select-Object -First 2)) {
    $c = $w.CommandLine -replace '"', ''
    "  pid=" + $w.ProcessId + " has_port=" + ($c -match 'remote-debugging-port')
    "  " + $c.Substring(0, [Math]::Min(300, $c.Length))
}
