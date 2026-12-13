param([int]$BasePort = 18081)
$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a  = 'C:\LDPlayer\LDPlayer9\adb.exe'
$apk = 'C:\px-signup\roblox_full.apk'
$out = 'C:\px-signup\farm5c.txt'
'' | Set-Content $out
function A($m) { $t = (Get-Date).ToString('HH:mm:ss'); Add-Content $out "$t $m"; Write-Output "$t $m" }

$nodes = @()
for ($i = 1; $i -le 5; $i++) {
    $nodes += [pscustomobject]@{ Idx = ($i + 2); Name = "LD9F$i"; Port = ($BasePort + $i - 1); Sess = $i; AdbPort = (5555 + 2 * ($i + 2)) }
}

foreach ($nd in $nodes) {
    (& $lc quit --index $nd.Idx) | Out-Null
}
Start-Sleep -Seconds 8
foreach ($nd in $nodes) {
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$($nd.Idx).config"
    $raw = [System.IO.File]::ReadAllText($cfg)
    if ($raw -notmatch 'adbDebug') {
        $raw = [regex]::Replace($raw, '^\s*\{', "{`r`n    `"basicSettings.adbDebug`": 1,", 1)
    } else {
        $raw = [regex]::Replace($raw, 'adbDebug"\s*:\s*\d+', '"basicSettings.adbDebug": 1')
    }
    [System.IO.File]::WriteAllText($cfg, $raw)
    $has = ((Get-Content $cfg) -match 'adbDebug"\s*:\s*1')
    A ("patch " + $nd.Name + " idx=" + $nd.Idx + " adbDebug=$has")
}

foreach ($nd in $nodes) { (& schtasks /run /tn "ldboot$($nd.Idx)") | Out-Null; A ("boot " + $nd.Name) }
Start-Sleep -Seconds 30

$pending = @($nodes)
for ($k = 0; $k -lt 26 -and $pending.Count -gt 0; $k++) {
    $still = @()
    foreach ($nd in $pending) {
        $dev = '127.0.0.1:' + $nd.AdbPort
        (& $a connect $dev) | Out-Null
        if ((((& $a devices) -join ' ') -match ([regex]::Escape($dev) + '\s+device'))) {
            $nd | Add-Member -NotePropertyName AdbOk -NotePropertyValue $true -Force
            A ("adb_ok " + $nd.Name + " " + $dev)
        } else { $still += $nd }
    }
    $pending = $still
    if ($pending.Count -gt 0) { Start-Sleep -Seconds 10 }
}
foreach ($nd in $nodes) { if (-not $nd.AdbOk) { $nd | Add-Member -NotePropertyName AdbOk -NotePropertyValue $false -Force; A ("adb_FAIL " + $nd.Name) } }

foreach ($nd in $nodes) {
    if (-not $nd.AdbOk) { continue }
    (& $lc installapp --index $nd.Idx --filename $apk) | Out-Null
    $dev = '127.0.0.1:' + $nd.AdbPort
    $v = ((& $a -s $dev shell dumpsys package com.roblox.client) | Select-String 'versionName' | Select-Object -First 1).Line
    A ("install " + $nd.Name + " [" + $v + "]")
}

$py = 'C:\Program Files\Python313\python.exe'
foreach ($nd in $nodes) {
    $ip = (& C:\Windows\System32\curl.exe -s --max-time 15 -x ("http://127.0.0.1:" + $nd.Port) https://api.ipify.org) -join ''
    if (-not $ip) {
        Start-Process -FilePath $py -ArgumentList 'C:\px-signup\relay_aw.py', '--port', $nd.Port, '--line', $nd.Sess, '--up', 'eu-1.nettify.xyz:8080', '--session', ('g' + $nd.Idx) -WindowStyle Hidden | Out-Null
        Start-Sleep -Seconds 6
        $ip = (& C:\Windows\System32\curl.exe -s --max-time 20 -x ("http://127.0.0.1:" + $nd.Port) https://api.ipify.org) -join ''
    }
    $nd | Add-Member -NotePropertyName ExitIp -NotePropertyValue $ip -Force
    A ("relay " + $nd.Name + " port=" + $nd.Port + " exit=$ip")
}

$procs = @()
foreach ($nd in $nodes) {
    if (-not $nd.AdbOk) { continue }
    if (-not $nd.ExitIp) { A ("skip " + $nd.Name + " no ip"); continue }
    $u = 'ldf' + (Get-Random -Minimum 1000000 -Maximum 9999999)
    $pw = 'Rk' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'aZ'
    A ("run " + $nd.Name + " user=$u port=" + $nd.Port + " sess=" + $nd.Sess)
    $arg = @('-NoProfile','-ExecutionPolicy','Bypass','-File','C:\px-signup\pt_land2.ps1','-U',$u,'-P',$pw,'-Idx',$nd.Idx,'-Port',$nd.Port,'-Sess',$nd.Sess)
    $procs += Start-Process -FilePath 'powershell.exe' -ArgumentList $arg -WindowStyle Hidden -PassThru
    Start-Sleep -Seconds 20
}
A ("parallel=" + $procs.Count)
foreach ($p in $procs) { $p.WaitForExit(900000) | Out-Null }
foreach ($nd in $nodes) {
    A ("--- " + $nd.Name + " ---")
    A (((Get-Content "C:\px-signup\ld_signup_$($nd.Idx).log" -Tail 9 2>$null)) -join "`r`n")
}
A 'FARM_C_DONE'
