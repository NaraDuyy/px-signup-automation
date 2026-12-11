$ErrorActionPreference = 'SilentlyContinue'
$files = @('C:\px-signup\proxy_vault.txt','C:\px-signup\proxy_main_backup.txt')
foreach ($f in $files) {
    if (-not (Test-Path $f)) { continue }
    $lines = Get-Content $f | Where-Object { $_.Trim() -ne '' }
    "$f lines=" + $lines.Count
    "  sample_hostport=" + (($lines[0] -split '@')[-1])
    foreach ($i in 0,1,2) {
        if ($i -ge $lines.Count) { break }
        $l = $lines[$i].Trim()
        $code = & curl.exe -s -o NUL -w "%{http_code}" -x $l --max-time 25 --noproxy '' 'https://www.roblox.com/'
        $hp = ($l -split '@')[-1]
        "  line$i ($hp) roblox_http=$code"
    }
    break
}
"--- proxy_up.py present ---"
(Test-Path 'C:\px-signup\proxy_up.py')
if (Test-Path 'C:\px-signup\proxy_up.py') { Get-Content 'C:\px-signup\proxy_up.py' -TotalCount 12 | ForEach-Object { "  " + $_ } }
