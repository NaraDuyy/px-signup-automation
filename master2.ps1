param([int]$Target = 30, [int]$MaxRounds = 8, [int]$PerRound = 4)
$out = 'C:\px-signup\go_m2.out'
function OkCount {
    $a = (Select-String -Path 'C:\px-signup\batch_18080.log' -Pattern 'rc=0' -ErrorAction SilentlyContinue | Measure-Object).Count
    $b = (Select-String -Path 'C:\px-signup\batch_18081.log' -Pattern 'rc=0' -ErrorAction SilentlyContinue | Measure-Object).Count
    return ($a + $b)
}
function DoneCount($f) { (Select-String -Path $f -Pattern 'done ' -ErrorAction SilentlyContinue | Measure-Object).Count }
$round = 0
while ($round -lt $MaxRounds) {
    $ok = OkCount
    Add-Content $out ("$(Get-Date -Format 'HH:mm:ss') top ok=$ok target=$Target")
    if ($ok -ge $Target) { break }
    $round++
    $d1 = DoneCount 'C:\px-signup\batch_18080.log'
    $d2 = DoneCount 'C:\px-signup\batch_18081.log'
    $rf = ' -ResetFirst'
    $c1 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch4.ps1 -Adb 127.0.0.1:5559 -Port 18080 -Sess r1 -Count ' + $PerRound + ' -Rotate -Idx 2' + $rf
    $c2 = 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch4.ps1 -Adb 127.0.0.1:5561 -Port 18081 -Sess r2 -Count ' + $PerRound + ' -Rotate -Idx 3' + $rf
    $r1 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c1 }
    Start-Sleep -Seconds 5
    $r2 = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $c2 }
    Add-Content $out ("$(Get-Date -Format 'HH:mm:ss') round=$round spawn=$($r1.ReturnValue)/$($r2.ReturnValue)")
    $t = Get-Date
    while (((Get-Date) - $t).TotalMinutes -lt 40) {
        if ((DoneCount 'C:\px-signup\batch_18080.log') -ge $d1 + $PerRound -and (DoneCount 'C:\px-signup\batch_18081.log') -ge $d2 + $PerRound) { break }
        Start-Sleep -Seconds 30
    }
    Add-Content $out ("$(Get-Date -Format 'HH:mm:ss') round=$round done ok=" + (OkCount))
}
Add-Content $out ("$(Get-Date -Format 'HH:mm:ss') FINAL ok=" + (OkCount))
