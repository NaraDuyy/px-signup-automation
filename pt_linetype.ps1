$out = 'C:\px-signup\linetype.txt'
'' | Set-Content $out
function A($m) { Add-Content $out $m }
$files = @('nettify.txt','vp_new.txt','vp_lines.txt','proxy.txt','proxy_vault.txt','proxy_main_backup.txt')
foreach ($f in $files) {
    $p = "C:\px-signup\$f"
    if (-not (Test-Path $p)) { A ("$f : absent"); continue }
    $line = (Get-Content $p | Where-Object { $_ -match '@' } | Select-Object -First 1)
    if (-not $line) { A ("$f : no user:pass@host line"); continue }
    $cred, $hp = $line.Split('@', 2)
    $uri = 'http://' + $cred + '@' + $hp
    $code = ((& C:\Windows\System32\curl.exe -s -m 25 -o NUL -w '%{http_code}' -x $uri https://api.ipify.org) 2>&1) -join ''
    $ip = ((& C:\Windows\System32\curl.exe -s -m 25 -x $uri https://api.ipify.org) 2>&1) -join ''
    $org = ''
    if ($ip -match '^\d+\.\d+\.\d+\.\d+$') {
        $j = ((& C:\Windows\System32\curl.exe -s -m 15 ("https://ipinfo.io/" + $ip.Trim() + "/json")) 2>&1) -join ''
        if ($j -match '"org":\s*"([^"]+)"') { $org = $Matches[1] }
        if ($j -match '"city":\s*"([^"]+)"') { $org = $org + ' @ ' + $Matches[1] }
    }
    A ("$f : http=" + $code + " exit=" + $ip.Trim() + " org=" + $org)
}
Add-Content $out ('vp gateways in relay cfg: ' + (((Select-String -Path 'C:\px-signup\relay_aw.py' -Pattern 'vaultproxies|nettify|na-dc|eu-dc' -ErrorAction SilentlyContinue | Select-Object -First 4 | ForEach-Object { $_.Line.Trim() }) -join ' || ')))
(Get-Content $out -Raw)
