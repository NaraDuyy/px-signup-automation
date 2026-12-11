$deadline = (Get-Date).AddMinutes(45)
while ((Get-Date) -lt $deadline) {
    $b1 = (Get-Content 'C:\px-signup\batch_18080.log' -Tail 1 -ErrorAction SilentlyContinue)
    $b2 = (Get-Content 'C:\px-signup\batch_18081.log' -Tail 1 -ErrorAction SilentlyContinue)
    if (("$b1" -match 'BATCH_COMPLETE') -and ("$b2" -match 'BATCH_COMPLETE')) { break }
    Start-Sleep -Seconds 30
}
Add-Content 'C:\px-signup\go_extra.out' ((Get-Date -Format 'HH:mm:ss') + ' first-pair-complete, starting +5')
$c1 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch3.ps1 -Adb 127.0.0.1:5559 -Port 18080 -Sess 1 -Count 5'
$c2 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch3.ps1 -Adb 127.0.0.1:5561 -Port 18081 -Sess 2 -Count 5'
$r1 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c1 }
Start-Sleep -Seconds 4
$r2 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c2 }
Add-Content 'C:\px-signup\go_extra.out' ("spawn1=$($r1.ReturnValue) spawn2=$($r2.ReturnValue)")
