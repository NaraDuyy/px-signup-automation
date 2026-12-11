$py = 'C:\PROGRA~1\Python313\python.exe'
$cred = (Get-Content 'C:\px-signup\vp_new.txt' -Raw).Trim()
$hostPort = 'na-dc.vaultproxies.com:10808'
$user, $pw = $cred.Split(':', 2)
$line = $user + '-sess-base0' + ':' + $pw + '@' + $hostPort
Set-Content 'C:\px-signup\vp_lines.txt' -Value $line -Encoding ASCII
"vp_lines_written=1 user_prefix=" + $user
Get-Process python -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq 'C:\Program Files\Python313\python.exe' } | ForEach-Object {
    $cl = (Get-CimInstance Win32_Process -Filter "ProcessId=$($_.Id)").CommandLine
    if ($cl -match 'relay_vp') { Stop-Process -Id $_.Id -Force; "killed_old_relay=$($_.Id)" }
}
$cmd = '"' + $py + '" C:\px-signup\relay_vp.py --port 18080 --session test01'
$p = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd /c start "" /b ' + $cmd }
"spawn_rc=$($p.ReturnValue)"
Start-Sleep -Seconds 4
"---- relay log ----"
if (Test-Path 'C:\px-signup\relay_vp_18080.log') { Get-Content 'C:\px-signup\relay_vp_18080.log' -Tail 3 }
"---- curl through relay ----"
& curl.exe -s -m 25 -x http://127.0.0.1:18080 https://api.ipify.org
""
"---- direct curl (should be blocked) ----"
& curl.exe -s -m 8 -o NUL -w "%{http_code}" https://www.roblox.com
