$py = 'C:\Program Files\Python313\python.exe'
$cred = (Get-Content 'C:\px-signup\vp_new.txt' -Raw).Trim()
$user, $pw = $cred.Split(':', 2)
$line = $user + '-sess-sticky1' + ':' + $pw + '@na-dc.vaultproxies.com:10808'
Set-Content 'C:\px-signup\vp_lines.txt' -Value $line -Encoding ASCII
$cmd = '"' + $py + '" C:\px-signup\relay_vp.py --port 18080 --session sticky1'
$p = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd /c start "relayvp" /min ' + $cmd }
"spawn_rc=$($p.ReturnValue)"
Start-Sleep -Seconds 5
$c = Get-NetTCPConnection -LocalPort 18080 -State Listen -ErrorAction SilentlyContinue
"listen=" + (($c | Measure-Object).Count)
$hosts = @('https://api.ipify.org/', 'https://www.roblox.com/', 'https://assetdelivery.roblox.com/v1/asset?id=72939112447593', 'https://auth.roblox.com/v1/usernames/validate?context=Signup&username=vptest9182&birthday=1991-01-01')
foreach ($h in $hosts) {
    $code = & curl.exe -s -m 25 -o NUL -w '%{http_code}' -x http://127.0.0.1:18080 $h
    "{0,-70} {1}" -f $h.Substring(0, [Math]::Min(68, $h.Length)), $code
}
