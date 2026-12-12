$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
$log = 'C:\px-signup\pt20_spawn.txt'
Set-Content $log -Value ('=== task run ' + (Get-Date -Format 'HH:mm:ss') + ' ===') -Encoding ASCII
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'ld_signup_pt\.ps1' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Get-CimInstance Win32_Process -Filter "Name='python.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'relay_aw\.py' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Add-Content $log -Value 'cleaned=1' -Encoding ASCII
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$n = 0
$procs = @()
foreach ($i in $slots) {
    $port = 18081 + $n
    $dev = '127.0.0.1:' + (5555 + (2 * $i))
    & $adm connect $dev 2>&1 | Out-Null
    & $adm -s $dev shell am force-stop com.roblox.client 2>&1 | Out-Null
    & $adm -s $dev shell settings delete global http_proxy 2>&1 | Out-Null
    $u = 'ldz' + (Get-Random -Minimum 1000000 -Maximum 9999999)
    $p = 'Px' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'q'
    $o = "C:\px-signup\pt20_$i.out"
    $e = "C:\px-signup\pt20_${i}_err.out"
    $a = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', 'C:\px-signup\ld_signup_pt.ps1',
        '-U', $u, '-P', $p, '-Adb', $dev, '-ProxyPort', "$port", '-Sess', "t$i", '-Rotate', '-Year', '2005')
    $proc = Start-Process -FilePath 'powershell.exe' -ArgumentList $a -RedirectStandardOutput $o -RedirectStandardError $e -WindowStyle Hidden -PassThru
    $procs += $proc
    Add-Content $log -Value ('idx=' + $i + ' port=' + $port + ' user=' + $u + ' pid=' + $proc.Id) -Encoding ASCII
    $n++
    Start-Sleep -Seconds 8
}
Add-Content $log -Value ('spawned=' + $n + ' waiting ' + (Get-Date -Format 'HH:mm:ss')) -Encoding ASCII
foreach ($pr in $procs) { try { $pr.WaitForExit(900000) | Out-Null } catch {} }
$done = 0
foreach ($pr in $procs) { if ($pr.HasExited) { $done++ } }
Add-Content $log -Value ('waited done=' + $done + '/' + $procs.Count + ' at ' + (Get-Date -Format 'HH:mm:ss')) -Encoding ASCII
