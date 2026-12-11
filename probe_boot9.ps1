$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
"---- direct NAT probe 172.16.1.44:5555 ----"
& $a connect 172.16.1.44:5555
& $a -s 172.16.1.44:5555 shell getprop sys.boot_completed
& $a -s 172.16.1.44:5555 shell getprop init.svc.bootanim
"---- cpu delta per box (5s) ----"
$p1 = @{}
Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" | ForEach-Object {
    if ($_.CommandLine -match 'comment\s+(\S+)') { $p1[$matches[1]] = $_.KernelModeTime + $_.UserModeTime }
}
Start-Sleep -Seconds 5
Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" | ForEach-Object {
    if ($_.CommandLine -match 'comment\s+(\S+)') {
        $n = $matches[1]
        $t2 = $_.KernelModeTime + $_.UserModeTime
        $d = 0
        if ($p1.ContainsKey($n)) { $d = [int](($t2 - $p1[$n]) / 100000) }
        "$n cpu_5s=$d"
    }
}
"---- port map ----"
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | Sort-Object LocalPort | ForEach-Object { $_.LocalPort }
