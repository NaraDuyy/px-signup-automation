$root = Join-Path $env:LOCALAPPDATA 'Roblox\UniversalApp\WebView2-instances'
$dirs = Get-ChildItem $root -Directory -ErrorAction SilentlyContinue
"instances=" + @($dirs).Count
$dirs | Sort-Object LastWriteTime -Descending | Select-Object -First 6 |
    ForEach-Object { "  " + $_.Name + " | " + $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm') }
"--- cookie names in newest instance ---"
$newest = $dirs | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"newest=" + $newest.Name
$ck = Join-Path $newest.FullName 'EBWebView\Default\Network\Cookies'
if (Test-Path $ck) {
    Copy-Item $ck 'C:\px-signup\_ck.db' -Force
    $py = @'
import sqlite3, shutil
c = sqlite3.connect(r"C:\px-signup\_ck.db")
rows = c.execute("select host_key, name, length(encrypted_value), expires_utc from cookies").fetchall()
print("cookie_rows", len(rows))
for h, n, l, e in rows[:14]:
    print("  ", h, n, "len", l)
'@
    $py | Out-File -Encoding ascii 'C:\px-signup\_ck.py'
    & 'C:\Program Files\Python313\python.exe' 'C:\px-signup\_ck.py'
} else {
    "no_cookie_db"
}
