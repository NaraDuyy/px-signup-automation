$ErrorActionPreference = 'SilentlyContinue'
$ports = (Get-NetTCPConnection -State Listen | Where-Object { $_.LocalPort -ge 9240 -and $_.LocalPort -le 9287 } |
    Select-Object -ExpandProperty LocalPort -Unique | Sort-Object)
"listening=" + ($ports.Count) + " -> " + ($ports -join ',')
foreach ($p in ($ports | Select-Object -First 3)) {
    $code = & curl.exe -s -o NUL -w "%{http_code}" --noproxy '*' --max-time 3 "http://127.0.0.1:$p/json/list"
    $txt = & curl.exe -s --noproxy '*' --max-time 3 "http://127.0.0.1:$p/json/list"
    "port=$p list_code=$code body_len=" + ($txt | Out-String).Trim().Length
    $v = & curl.exe -s --noproxy '*' --max-time 3 "http://127.0.0.1:$p/json/version"
    "port=$p version=" + (($v | Out-String).Trim() -replace '\s+', ' ').Substring(0, [Math]::Min(120, (($v | Out-String).Trim()).Length))
}
