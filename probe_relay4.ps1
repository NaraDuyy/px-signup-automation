$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
$cmd = 'cmd.exe /c ""C:\Program Files\Python313\python.exe" "C:\px-signup\relay_aw.py" >> C:\px-signup\relay.out 2>&1"'
$res = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd; CurrentDirectory = 'C:\px-signup' }
"spawn_rc=" + $res.ReturnValue + " pid=" + $res.ProcessId
Start-Sleep -Seconds 5
"--- listeners ---"
(netstat -ano | Select-String 'LISTENING' | Select-String ':18080') | ForEach-Object { "  " + $_.Line.Trim() }
"--- relay via loopback ---"
"ip=[" + ((& curl.exe -s --max-time 20 -x http://127.0.0.1:18080 https://api.ipify.org 2>$null) -join '') + "]"
"--- device -> relay ---"
(& $a connect $d) | Out-Null
$s = 'printf "CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\n\r\n" | toybox nc -w 5 172.168.1.228 18080; echo rc=$?'
$r = (& $a -s $d shell $s 2>&1) -join ' | '
"  [" + $r.Substring(0, [Math]::Min(180, $r.Length)) + "]"
"--- relay log ---"
Get-Content 'C:\px-signup\relay.log' | Select-Object -Last 4 | ForEach-Object { "  " + $_ }
