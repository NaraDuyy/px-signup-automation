$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\newacct.txt'
$lines = @()
$root = Join-Path $env:LOCALAPPDATA 'Roblox\UniversalApp\WebView2-instances'
$d = Get-ChildItem $root -Directory | Sort-Object LastWriteTime -Descending | Select-Object -First 6
$lines += "--- newest app profiles ---"
$lines += ($d | ForEach-Object { "  " + $_.Name + "  mtime=" + $_.LastWriteTime.ToString('MM-dd HH:mm') })
$recent = $d | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-40) }
$lines += "recent_profiles=" + @($recent).Count
foreach ($r in $recent) {
    $ck = Join-Path $r.FullName 'EBWebView\Default\Network\Cookies'
    if (-not (Test-Path $ck)) { $ck = Join-Path $r.FullName 'EBWebView\Default\Cookies' }
    $lines += "  " + $r.Name + " cookies_db=" + (Test-Path $ck) + " size=" + (Get-Item $ck).Length
    $tmp = 'C:\px-signup\_ckcheck.db'
    Copy-Item $ck $tmp -Force
    $py = @'
import sqlite3, sys
db = r"C:\px-signup\_ckcheck.db"
try:
    con = sqlite3.connect("file:%s?mode=ro" % db, uri=True)
    rows = con.execute("select host_key, name, length(encrypted_value) from cookies").fetchall()
    print("cookies=%d" % len(rows))
    for h, n, l in rows:
        if n in (".ROBLOSECURITY", "RBXEventTrackerV2", "RBXSessionTracker", "rbx-ip2"):
            print("  %s  %s  len=%d" % (h, n, l))
except Exception as e:
    print("err", e)
'@
    $py | Out-File 'C:\px-signup\_ckcheck.py' -Encoding ascii
    $lines += ("  ck: " + (((& 'C:\Program Files\Python313\python.exe' 'C:\px-signup\_ckcheck.py') -join ' | ')))
}
$lines | Out-File $out -Encoding ascii
