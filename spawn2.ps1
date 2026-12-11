$c1 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch3.ps1 -Adb 127.0.0.1:5559 -Port 18080 -Sess 1 -Count 15'
$c2 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch3.ps1 -Adb 127.0.0.1:5561 -Port 18081 -Sess 2 -Count 15'
$a = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c1 }
Start-Sleep -Seconds 3
$b = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c2 }
"spawn1=$($a.ReturnValue) spawn2=$($b.ReturnValue)"
Start-Sleep -Seconds 20
foreach ($p in 18080, 18081) { "listen_$p=" + ((Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue | Measure-Object).Count) }
"batch1=" + (Get-Content 'C:\px-signup\batch_18080.log' -Tail 2 -ErrorAction SilentlyContinue) -join ' | '
"batch2=" + (Get-Content 'C:\px-signup\batch_18081.log' -Tail 2 -ErrorAction SilentlyContinue) -join ' | '
