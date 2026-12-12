$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
$log = 'C:\px-signup\pt20_spawn.txt'
Set-Content $log -Value ('=== spawn ' + $slots.Count + ' ' + (Get-Date -Format 'HH:mm:ss') + ' ===') -Encoding ASCII
$n = 0
$rows = @()
foreach ($i in $slots) {
    $port = 18081 + $n
    $dev = '127.0.0.1:' + (5555 + (2 * $i))
    $u = 'ldz' + (Get-Random -Minimum 1000000 -Maximum 9999999)
    $p = 'Px' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'q'
    $o = "C:\px-signup\pt20_$i.out"
    $e = "C:\px-signup\pt20_${i}_err.out"
    $args = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', 'C:\px-signup\ld_signup_pt.ps1',
        '-U', $u, '-P', $p, '-Adb', $dev, '-ProxyPort', "$port", '-Sess', "t$i", '-Rotate', '-Year', '2005')
    Start-Process -FilePath 'powershell.exe' -ArgumentList $args -RedirectStandardOutput $o -RedirectStandardError $e -WindowStyle Hidden | Out-Null
    $rows += ('idx=' + $i + ' port=' + $port + ' adb=' + $dev + ' user=' + $u)
    Add-Content $log -Value ('idx=' + $i + ' port=' + $port + ' adb=' + $dev + ' user=' + $u) -Encoding ASCII
    $n++
    Start-Sleep -Seconds 8
}
Add-Content $log -Value ('spawned=' + $n + ' at ' + (Get-Date -Format 'HH:mm:ss')) -Encoding ASCII
'spawned=' + $n
