$inst = 'C:\Users\ADMIN\AppData\Local\Roblox\UniversalApp\WebView2-instances'
$targets = Get-ChildItem $inst -Directory -ErrorAction SilentlyContinue |
           Sort-Object LastWriteTime -Descending | Select-Object -First 3
foreach ($d in $targets) {
    "== " + $d.Name + " (" + $d.LastWriteTime.ToString('yyyy-MM-dd HH:mm') + ")"
    $h = Join-Path $d.FullName 'EBWebView\Default\History'
    if (Test-Path $h) {
        Copy-Item $h 'C:\px-signup\_hist.db' -Force -ErrorAction SilentlyContinue
        $py = @'
import sqlite3
try:
    c = sqlite3.connect(r"C:\px-signup\_hist.db")
    rows = c.execute("select url, visit_count, title from urls order by last_visit_time desc limit 12").fetchall()
    print("  urls", len(rows))
    for u, v, t in rows:
        print("   ", u[:130], "| v", v)
except Exception as e:
    print("  hist_err", type(e).__name__, str(e)[:60])
'@
        $py | Out-File -Encoding ascii 'C:\px-signup\_hist.py'
        & 'C:\Program Files\Python313\python.exe' 'C:\px-signup\_hist.py'
    } else {
        "  no_history"
    }
    $nps = Join-Path $d.FullName 'EBWebView\Default\Network Persistent State'
    if (Test-Path $nps) {
        $raw = Get-Content $nps -Raw
        $doms = [regex]::Matches($raw, '"([a-z0-9.-]*roblox[a-z0-9.-]*)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
        "  roblox_domains=" + ($doms -join ' ')
    }
}
