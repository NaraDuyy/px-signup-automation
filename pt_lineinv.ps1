$out = 'C:\px-signup\lineinv.txt'
'' | Set-Content $out
function A($m) { Add-Content $out $m }
$seen = @{}
foreach ($f in (Get-ChildItem 'C:\px-signup\*.txt' -ErrorAction SilentlyContinue)) {
    $first = $null
    foreach ($l in (Get-Content $f.FullName -TotalCount 40 -ErrorAction SilentlyContinue)) {
        if ($l -match '^[^:]+:[^@]+@[^:]+:\d+') { $first = $l.Trim(); break }
    }
    if (-not $first) { continue }
    $host_ = $first.Split('@')[1]
    if ($seen.ContainsKey($host_)) { A ($f.Name + ' : dup host ' + $host_); continue }
    $seen[$host_] = 1
    $cred, $hp = $first.Split('@', 2)
    $uri = 'http://' + $cred + '@' + $hp
    $code = ((& C:\Windows\System32\curl.exe -s -m 20 -o NUL -w '%{http_code}' -x $uri https://api.ipify.org) 2>&1) -join ''
    $ip = (((& C:\Windows\System32\curl.exe -s -m 20 -x $uri https://api.ipify.org) 2>&1) -join '').Trim()
    $org = ''
    if ($ip -match '^\d+\.\d+\.\d+\.\d+$') {
        $j = ((& C:\Windows\System32\curl.exe -s -m 15 ("https://ipinfo.io/" + $ip + "/json")) 2>&1) -join ''
        if ($j -match '"org":\s*"([^"]+)"') { $org = $Matches[1] }
        if ($j -match '"city":\s*"([^"]+)"') { $org = $org + ' @ ' + $Matches[1] }
    }
    A ($f.Name + ' | host=' + $host_ + ' | http=' + $code + ' | exit=' + $ip + ' | ' + $org)
}
A ('files_checked=' + @($seen.Keys).Count)
(Get-Content $out -Raw)
