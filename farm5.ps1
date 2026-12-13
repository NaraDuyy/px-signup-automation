param([int]$Count = 5, [int]$BasePort = 18081)
$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a  = 'C:\LDPlayer\LDPlayer9\adb.exe'
$apk = 'C:\px-signup\roblox_full.apk'
$out = 'C:\px-signup\farm5.txt'
$state = 'C:\px-signup\farm5_state.txt'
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

function MaxIdx {
    $mx = 0
    foreach ($l in (& $lc list2)) { $p = ($l -split ',')[0]; if ($p -match '^\d+$') { if ([int]$p -gt $mx) { $mx = [int]$p } } }
    return $mx
}

# ---------- phase 1: create + fingerprint + geometry (all stopped) ----------
$nodes = @()
for ($i = 1; $i -le $Count; $i++) {
    $name = "LD9F$i"
    (& $lc add --name $name) | Out-Null
    Start-Sleep -Seconds 3
    $n = MaxIdx
    $f = $fps[($i - 1) % $fps.Count]
    $r = (& $lc modify --index $n --resolution 720,1280,320 --cpu 2 --memory 2048 `
            --manufacturer $f.m --model $f.mo --imei auto --imsi auto --simserial auto `
            --androidid auto --mac auto --autorotate 0 --root 1) 2>&1
    A ("create i=$i idx=$n fp=" + $f.m + '/' + $f.mo + " modify_rc=$LASTEXITCODE out=[" + ($r -join ' ') + "]")
    # adbDebug must exist before first boot
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$n.config"
    if (Test-Path $cfg) {
        $raw = [System.IO.File]::ReadAllText($cfg)
        if ($raw -match '"basicSettings\.adbDebug"') { $raw = $raw -replace '"basicSettings\.adbDebug"\s*:\s*\d+', '"basicSettings.adbDebug": 1' }
        elseif ($raw -match '"basicSettings"\s*:\s*\{') { $raw = $raw -replace '("basicSettings"\s*:\s*\{)', "`$1`r`n        `"adbDebug`": 1," }
        [System.IO.File]::WriteAllText($cfg, $raw)
    }
    A ("  cfg_adbDebug=" + [bool]((Get-Content $cfg) -match 'adbDebug"\s*:\s*1'))
    $nodes += [pscustomobject]@{ Idx = $n; Name = $name; Port = ($BasePort + $i - 1); Sess = $i; AdbPort = (5555 + 2 * $n) }
    S ("created idx=$n name=$name port=" + ($BasePort + $i - 1))
}

# ---------- phase 2: boot tasks + wait for adb ----------
$tpl = 'C:\px-signup\ld2boot.xml'
if (-not (Test-Path $tpl)) { (& schtasks /query /tn ld2boot /xml) | Set-Content $tpl }
foreach ($nd in $nodes) {
    $xml = Get-Content $tpl -Raw
    $xml = $xml -replace '<Arguments>.*?</Arguments>', ('<Arguments>launch --index ' + $nd.Idx + '</Arguments>')
    $tf = "C:\px-signup\ldboot$($nd.Idx).xml"
    Set-Content $tf $xml -Encoding Unicode
    (& schtasks /create /tn "ldboot$($nd.Idx)" /xml $tf /f) | Out-Null
    (& schtasks /run /tn "ldboot$($nd.Idx)") | Out-Null
    A ("boot_task idx=" + $nd.Idx)
}
Start-Sleep -Seconds 20
foreach ($nd in $nodes) {
    $dev = '127.0.0.1:' + $nd.AdbPort
    $ok = $false
    for ($k = 0; $k -lt 30; $k++) {
        (& $a connect $dev) | Out-Null
        if ((((& $a devices) -join ' ') -match ([regex]::Escape($dev) + '\s+device'))) { $ok = $true; break }
        Start-Sleep -Seconds 10
    }
    $nd | Add-Member -NotePropertyName AdbOk -NotePropertyValue $ok -Force
    A ("adb idx=" + $nd.Idx + " dev=$dev ok=$ok")
    S ("adb idx=" + $nd.Idx + " ok=$ok")
}

# ---------- phase 3: client install ----------
foreach ($nd in $nodes) {
    if (-not $nd.AdbOk) { continue }
    $r = (& $lc installapp --index $nd.Idx --filename $apk) 2>&1
    A ("install idx=" + $nd.Idx + " out=[" + ($r -join ' ') + "]")
    $dev = '127.0.0.1:' + $nd.AdbPort
    $v = ((& $a -s $dev shell dumpsys package com.roblox.client) | Select-String 'versionName' | Select-Object -First 1).Line
    A ("  ver idx=" + $nd.Idx + " [" + $v + "]")
}

# ---------- phase 4: relays ----------
$py = 'C:\Program Files\Python313\python.exe'
foreach ($nd in $nodes) {
    Start-Process -FilePath $py -ArgumentList 'C:\px-signup\relay_aw.py', '--port', $nd.Port, '--line', $nd.Sess, '--up', 'eu-1.nettify.xyz:8080', '--session', ('f' + $nd.Idx) -WindowStyle Hidden | Out-Null
}
Start-Sleep -Seconds 8
foreach ($nd in $nodes) {
    $ip = (& C:\Windows\System32\curl.exe -s --max-time 20 -x ("http://127.0.0.1:" + $nd.Port) https://api.ipify.org) -join ''
    A ("relay idx=" + $nd.Idx + " port=" + $nd.Port + " exit=$ip")
    $nd | Add-Member -NotePropertyName ExitIp -NotePropertyValue $ip -Force
}

# ---------- phase 5: parallel signup ----------
$procs = @()
foreach ($nd in $nodes) {
    if (-not $nd.AdbOk -or -not $nd.ExitIp) { A ("skip idx=" + $nd.Idx); continue }
    $u = 'ldf' + (Get-Random -Minimum 1000000 -Maximum 9999999)
    $pw = 'Rk' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'aZ'
    A ("run idx=" + $nd.Idx + " user=$u port=" + $nd.Port + " sess=" + $nd.Sess)
    $arg = @('-NoProfile','-ExecutionPolicy','Bypass','-File','C:\px-signup\pt_land2.ps1','-U',$u,'-P',$pw,'-Idx',$nd.Idx,'-Port',$nd.Port,'-Sess',$nd.Sess)
    $procs += Start-Process -FilePath 'powershell.exe' -ArgumentList $arg -WindowStyle Hidden -PassThru
    Start-Sleep -Seconds 15
}
A ("waiting on " + $procs.Count + " parallel signups")
foreach ($p in $procs) { $p.WaitForExit(600000) | Out-Null }

# ---------- phase 6: report ----------
foreach ($nd in $nodes) {
    $lg = "C:\px-signup\ld_signup_$($nd.Idx).log"
    A ("--- idx=" + $nd.Idx + " log tail ---")
    A (((Get-Content $lg -Tail 8 2>$null)) -join "`r`n")
    S ("done idx=" + $nd.Idx)
}
A 'FARM_DONE'
