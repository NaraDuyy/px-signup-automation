param([int]$Target = 30, [int]$MaxRounds = 4)
$out = 'C:\px-signup\go_master.out'
function OkCount {
    $a = (Select-String -Path 'C:\px-signup\batch_18080.log' -Pattern 'rc=0' -ErrorAction SilentlyContinue | Measure-Object).Count
    $b = (Select-String -Path 'C:\px-signup\batch_18081.log' -Pattern 'rc=0' -ErrorAction SilentlyContinue | Measure-Object).Count
    return ($a + $b)
}
function DoneCount($f) { (Select-String -Path $f -Pattern 'done ' -ErrorAction SilentlyContinue | Measure-Object).Count }
# wait for the in-flight pair to finish
$t0 = Get-Date
while (((Get-Date) - $t0).TotalMinutes -lt 20) {
    $t1 = (Get-Content 'C:\px-signup\batch_18080.log' -Tail 1)
    $t2 = (Get-Content 'C:\px-signup\batch_18081.log' -Tail 1)
    if (("$t1" -match 'BATCH_COMPLETE') -and ("$t2" -match 'BATCH_COMPLETE')) { break }
    Start-Sleep -Seconds 20
}
Add-Content $out ("$(Get-Date -Format 'HH:mm:ss') start ok=" + (OkCount))
$round = 0
while ($round -lt $MaxRounds) {
    if ((OkCount) -ge $Target) { break }
    $round++
    $d1 = DoneCount 'C:\px-signup\batch_18080.log'
    $d2 = DoneCount 'C:\px-signup\batch_18081.log'
    $c1 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch3.ps1 -Adb 127.0.0.1:5559 -Port 18080 -Sess r1 -Count 5 -Rotate'
    $c2 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch3.ps1 -Adb 127.0.0.1:5561 -Port 18081 -Sess r2 -Count 5 -Rotate'
    $r1 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c1 }
    Start-Sleep -Seconds 5
    $r2 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c2 }
    Add-Content $out ("$(Get-Date -Format 'HH:mm:ss') round=$round spawn=$($r1.ReturnValue)/$($r2.ReturnValue)")
    $t = Get-Date
    while (((Get-Date) - $t).TotalMinutes -lt 30) {
        if ((DoneCount 'C:\px-signup\batch_18080.log') -ge $d1 + 5 -and (DoneCount 'C:\px-signup\batch_18081.log') -ge $d2 + 5) { break }
        Start-Sleep -Seconds 30
    }
    Add-Content $out ("$(Get-Date -Format 'HH:mm:ss') round=$round ok=" + (OkCount))
}
Add-Content $out ("$(Get-Date -Format 'HH:mm:ss') FINAL ok=" + (OkCount))
