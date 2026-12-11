$ErrorActionPreference = 'SilentlyContinue'
"env_present=" + (Test-Path 'C:\px-signup\coldproxies.env')
"keys=" + ((Get-Content 'C:\px-signup\coldproxies.env' | Where-Object { $_ -match '=' } | ForEach-Object { ($_ -split '=')[0].Trim() }) -join ',')
"--- generate ---"
$py = 'C:\Program Files\Python313\python.exe'
& $py 'C:\px-signup\cold_refill.py' 5 10 2>&1 | ForEach-Object { "  " + ($_ -replace '[A-Za-z0-9]{20,}','<redacted>') }
"--- test lines ---"
$lines = Get-Content 'C:\px-signup\proxy.txt' -ErrorAction SilentlyContinue | Where-Object { $_.Trim() -ne '' }
"count=" + $lines.Count
for ($i = 0; $i -lt [Math]::Min(3, $lines.Count); $i++) {
    $l = $lines[$i].Trim()
    $code = & cmd.exe /c ("curl.exe -sS -o NUL -w `"code=%{http_code}`" --max-time 25 -x `"" + $l + "`" https://www.roblox.com/ 2>&1")
    $ip = & cmd.exe /c ("curl.exe -sS --max-time 25 -x `"" + $l + "`" https://api.ipify.org 2>&1")
    "  line$i " + ($l -split '@')[-1] + " -> " + $code + " exit_ip=" + $ip
}
