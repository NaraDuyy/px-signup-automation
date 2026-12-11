$c = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch3.ps1 -Adb 127.0.0.1:5559 -Port 18080 -Sess 1 -Count 1'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c }
"spawn=$($r.ReturnValue)"
