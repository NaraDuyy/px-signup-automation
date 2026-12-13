param([int]$Count = 5, [int]$BasePort = 18081)
$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a  = 'C:\LDPlayer\LDPlayer9\adb.exe'
$apk = 'C:\px-signup\roblox_full.apk'
$out = 'C:\px-signup\farm5b.txt'
$state = 'C:\px-signup\farm5b_state.txt'
'' | Set-Content $out
'' | Set-Content $state
function A($m) { $t = (Get-Date).ToString('HH:mm:ss'); Add-Content $out "$t $m"; Write-Output "$t $m" }
function S($m) { Add-Content $state $m }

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
        if ($p.Count -ge 2 -and $p[0] -match '^\d+$') {
            $i = [int]$p[0]
            if ($i -lt 1000) { $h[$p[1]] = $i }
        }
    }
    return $h
}

$map = Map
A ('existing=' + (($map.Keys | Sort-Object) -join ', '))
$nodes = @()
for ($i = 1; $i -le $Count; $i++) {
    $name = "LD9F$i"
    if (-not $map.ContainsKey($name)) { (& $lc add --name $name) | Out-Null; Start-Sleep -Seconds 3; $map = Map }
    if (-not $map.ContainsKey($name)) { A ("MISSING $name"); continue }
    $n = $map[$name]
    $f = $fps[($i - 1) % $fps.Count]
    (& $lc quit --index $n) | Out-Null
    $r = (& $lc modify --index $n --resolution 720,1280,320 --cpu 2 --memory 2048 `
            --manufacturer $f.m --model $f.mo --imei auto --imsi auto --simserial auto `
            --androidid auto --mac auto --autorotate 0 --root 1) 2>&1
    A ("cfg i=$i name=$name idx=$n fp=" + $f.m + '/' + $f.mo + " rc=$LASTEXITCODE [" + ($r -join ' ') + "]")
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$n.config"
    if (Test-Path $cfg) {
        $raw = [System.IO.File]::ReadAllText($cfg)
        if ($raw -match '"basicSettings\.adbDebug"') { $raw = $raw -replace '"basicSettings\.adbDebug"\s*:\s*\d+', '"basicSettings.adbDebug": 1' }
        elseif ($raw -match '"basicSettings"\s*:\s*\{') { $raw = $raw -replace '("basicSettings"\s*:\s*\{)', "`$1`r`n        `"adbDebug`": 1," }
        [System.IO.File]::WriteAllText($cfg, $raw)
    }
    $chk = ((Get-Content $cfg) -match 'adbDebug"\s*:\s*1')
    $wh = ((Get-Content $cfg) -match '"width"\s*:\s*720')
    A ("  adbDebug=$chk width720=$wh")
    $nodes += [pscustomobject]@{ Idx = $n; Name = $name; Port = ($BasePort + $i - 1); Sess = $i; AdbPort = (5555 + 2 * $n) }
    S ("cfg idx=$n name=$name")
}
A ('nodes=' + (($nodes | ForEach-Object { $_.Name + ':' + $_.Idx }) -join ' '))

$tpl = 'C:\px-signup\ld2boot.xml'
if (-not (Test-Path $tpl)) { (& schtasks /query /tn ld2boot /xml) | Set-Content $tpl }
foreach ($nd in $nodes) {
    $xml = Get-Content $tpl -Raw
    $xml = $xml -replace '<Arguments>.*?</Arguments>', ('<Arguments>launch --index ' + $nd.Idx + '</Arguments>')
    Set-Content "C:\px-signup\ldboot$($nd.Idx).xml" $xml -Encoding Unicode
    (& schtasks /create /tn "ldboot$($nd.Idx)" /xml "C:\px-signup\ldboot$($nd.Idx).xml" /f) | Out-Null
    (& schtasks /run /tn "ldboot$($nd.Idx)") | Out-Null
    A ("boot idx=" + $nd.Idx)
}
Start-Sleep -Seconds 25
foreach ($nd in $nodes) {
    $dev = '127.0.0.1:' + $nd.AdbPort
    $ok = $false
    for ($k = 0; $k -lt 24; $k++) {
        (& $a connect $dev) | Out-Null
        if ((((& $a devices) -join ' ') -match ([regex]::Escape($dev) + '\s+device'))) { $ok = $true; break }
        Start-Sleep -Seconds 10
    }
    $nd | Add-Member -NotePropertyName AdbOk -NotePropertyValue $ok -Force
    A ("adb " + $nd.Name + " dev=$dev ok=$ok")
    S ("adb idx=" + $nd.Idx + " ok=$ok")
}

foreach ($nd in $nodes) {
    if (-not $nd.AdbOk) { continue }
    (& $lc installapp --index $nd.Idx --filename $apk) | Out-Null
    $dev = '127.0.0.1:' + $nd.AdbPort
    $v = ((& $a -s $dev shell dumpsys package com.roblox.client) | Select-String 'versionName' | Select-Object -First 1).Line
    A ("install " + $nd.Name + " ver[" + $v + "]")
}

$py = 'C:\Program Files\Python313\python.exe'
foreach ($nd in $nodes) {
    Start-Process -FilePath $py -ArgumentList 'C:\px-signup\relay_aw.py', '--port', $nd.Port, '--line', $nd.Sess, '--up', 'eu-1.nettify.xyz:8080', '--session', ('f' + $nd.Idx) -WindowStyle Hidden | Out-Null
}
Start-Sleep -Seconds 8
foreach ($nd in $nodes) {
    $ip = (& C:\Windows\System32\curl.exe -s --max-time 20 -x ("http://127.0.0.1:" + $nd.Port) https://api.ipify.org) -join ''
    A ("relay " + $nd.Name + " port=" + $nd.Port + " exit=$ip")
    $nd | Add-Member -NotePropertyName ExitIp -NotePropertyValue $ip -Force
}

$procs = @()
foreach ($nd in $nodes) {
    if (-not $nd.AdbOk -or -not $nd.ExitIp) { A ("skip " + $nd.Name); continue }
    $u = 'ldf' + (Get-Random -Minimum 1000000 -Maximum 9999999)
    $pw = 'Rk' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'aZ'
    A ("run " + $nd.Name + " user=$u port=" + $nd.Port + " sess=" + $nd.Sess)
    $arg = @('-NoProfile','-ExecutionPolicy','Bypass','-File','C:\px-signup\pt_land2.ps1','-U',$u,'-P',$pw,'-Idx',$nd.Idx,'-Port',$nd.Port,'-Sess',$nd.Sess)
    $procs += Start-Process -FilePath 'powershell.exe' -ArgumentList $arg -WindowStyle Hidden -PassThru
    Start-Sleep -Seconds 18
}
A ("parallel=" + $procs.Count)
foreach ($p in $procs) { $p.WaitForExit(900000) | Out-Null }

foreach ($nd in $nodes) {
    A ("--- " + $nd.Name + " tail ---")
    A (((Get-Content "C:\px-signup\ld_signup_$($nd.Idx).log" -Tail 8 2>$null)) -join "`r`n")
}
A 'FARM_DONE'
