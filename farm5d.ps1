param([int]$BasePort = 18081)
$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a  = 'C:\LDPlayer\LDPlayer9\adb.exe'
$out = 'C:\px-signup\farm5d.txt'
'' | Set-Content $out
function A($m) { $t = (Get-Date).ToString('HH:mm:ss'); Add-Content $out "$t $m"; Write-Output "$t $m" }

$fps = @(
    @{ m = 'asus';    mo = 'ASUS_Z00DUO' },
    @{ m = 'samsung'; mo = 'SM-G975F' },
    @{ m = 'Xiaomi';  mo = 'Redmi Note 9S' },
    @{ m = 'OPPO';    mo = 'CPH2185' },
    @{ m = 'HUAWEI';  mo = 'ELE-L29' }
)
function Map {
    $h = @{}
    foreach ($l in (& $lc list2)) {
        $p = $l -split ','
        if ($p.Count -ge 2 -and $p[0] -match '^\d+$') { $i = [int]$p[0]; if ($i -lt 1000) { $h[$p[1]] = $i } }
    }
    return $h
}
$map = Map
$nodes = @()
for ($i = 1; $i -le 5; $i++) {
    $name = "LD9G$i"
    if (-not $map.ContainsKey($name)) {
        (& $lc copy --name $name --from 2) | Out-Null
        Start-Sleep -Seconds 6
        $map = Map
    }
    if (-not $map.ContainsKey($name)) { A ("MISSING " + $name); continue }
    $n = $map[$name]
    $f = $fps[$i - 1]
    (& $lc quit --index $n) | Out-Null
    Start-Sleep -Seconds 3
    (& $lc modify --index $n --resolution 720,1280,320 --cpu 2 --memory 2048 `
        --manufacturer $f.m --model $f.mo --imei auto --imsi auto --simserial auto `
        --androidid auto --mac auto --autorotate 0 --root 1) | Out-Null
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$n.config"
    $raw = [System.IO.File]::ReadAllText($cfg)
    if ($raw -notmatch 'adbDebug') { $raw = [regex]::Replace($raw, '^\s*\{', "{`r`n    `"basicSettings.adbDebug`": 1,", 1); [System.IO.File]::WriteAllText($cfg, $raw) }
    A ("cfg " + $name + " idx=" + $n + " fp=" + $f.m + '/' + $f.mo)
    $nodes += [pscustomobject]@{ Idx = $n; Name = $name; Port = ($BasePort + $i - 1); Sess = $i; AdbPort = (5555 + 2 * $n) }
}
A ('nodes=' + (($nodes | ForEach-Object { $_.Name + ':' + $_.Idx }) -join ' '))

$tpl = 'C:\px-signup\ld2boot.xml'
foreach ($nd in $nodes) {
    $xml = (Get-Content $tpl -Raw) -replace '<Arguments>.*?</Arguments>', ('<Arguments>launch --index ' + $nd.Idx + '</Arguments>')
    Set-Content "C:\px-signup\ldg$($nd.Idx).xml" $xml -Encoding Unicode
    (& schtasks /create /tn "ldg$($nd.Idx)" /xml "C:\px-signup\ldg$($nd.Idx).xml" /f) | Out-Null
    (& schtasks /run /tn "ldg$($nd.Idx)") | Out-Null
    A ("boot " + $nd.Name + " idx=" + $nd.Idx)
}
Start-Sleep -Seconds 30
$pending = @($nodes)
for ($k = 0; $k -lt 26 -and $pending.Count -gt 0; $k++) {
    $still = @()
    $alld = (& $a devices) -join ' '
    foreach ($nd in $pending) {
        $dev = '127.0.0.1:' + $nd.AdbPort
        (& $a connect $dev) | Out-Null
        if ($alld -match ([regex]::Escape($dev) + '\s+device')) {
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
    $dev = '127.0.0.1:' + $nd.AdbPort
    $v = ((& $a -s $dev shell dumpsys package com.roblox.client) | Select-String 'versionName' | Select-Object -First 1).Line
    $mo = ((& $a -s $dev shell getprop ro.product.model) -join '')
    $sr = ((& $a -s $dev shell getprop ro.serialno) -join '')
    $an = ((& $a -s $dev shell settings get secure android_id) -join '')
    A ("id " + $nd.Name + " model=$mo serial=$sr aid=$an ver[" + $v + "]")
}

$procs = @()
foreach ($nd in $nodes) {
    if (-not $nd.AdbOk) { continue }
    $ip = (& C:\Windows\System32\curl.exe -s --max-time 15 -x ("http://127.0.0.1:" + $nd.Port) https://api.ipify.org) -join ''
    if (-not $ip) {
        Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\relay_aw.py', '--port', $nd.Port, '--line', $nd.Sess, '--up', 'eu-1.nettify.xyz:8080', '--session', ('h' + $nd.Idx) -WindowStyle Hidden | Out-Null
        Start-Sleep -Seconds 6
        $ip = (& C:\Windows\System32\curl.exe -s --max-time 20 -x ("http://127.0.0.1:" + $nd.Port) https://api.ipify.org) -join ''
    }
    A ("relay " + $nd.Name + " port=" + $nd.Port + " exit=$ip")
    if (-not $ip) { continue }
    $u = 'ldg' + (Get-Random -Minimum 1000000 -Maximum 9999999)
    $pw = 'Tv' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'aQ'
    A ("run " + $nd.Name + " user=$u port=" + $nd.Port)
    $arg = @('-NoProfile','-ExecutionPolicy','Bypass','-File','C:\px-signup\pt_land2.ps1','-U',$u,'-P',$pw,'-Idx',$nd.Idx,'-Port',$nd.Port,'-Sess',$nd.Sess)
    $procs += Start-Process -FilePath 'powershell.exe' -ArgumentList $arg -WindowStyle Hidden -PassThru
    Start-Sleep -Seconds 20
}
A ("parallel=" + $procs.Count)
foreach ($p in $procs) { $p.WaitForExit(900000) | Out-Null }
foreach ($nd in $nodes) { A ("--- " + $nd.Name + " ---"); A (((Get-Content "C:\px-signup\ld_signup_$($nd.Idx).log" -Tail 9 2>$null)) -join "`r`n") }
A 'FARM_D_DONE'
