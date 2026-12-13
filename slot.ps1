param([int]$Slot = 1, [int]$Minutes = 120)
$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a  = 'C:\LDPlayer\LDPlayer9\adb.exe'
$csv = 'C:\px-signup\farm_loop.csv'
$name = "SLA$Slot"
$port = 18080 + $Slot
$end = (Get-Date).AddMinutes($Minutes)
$models = @('ASUS_Z00DUO','SM-G975F','Redmi Note 9S','CPH2185','ELE-L29','Pixel 4a','M2007J20CG','SM-A515F','V2027','CPH2219')
$mans   = @('asus','samsung','Xiaomi','OPPO','HUAWEI','Google','Xiaomi','samsung','vivo','OPPO')

function L($m) { Add-Content $csv $m }
function Map {
    $h = @{}
    foreach ($l in (& $lc list2)) {
        $p = $l -split ','
        if ($p.Count -ge 2 -and $p[0] -match '^\d+$') { $i = [int]$p[0]; if ($i -lt 1000) { $h[$p[1]] = $i } }
    }
    return $h
}
function Hex16 { -join ((1..16) | ForEach-Object { '{0:x}' -f (Get-Random -Maximum 16) }) }
function Fingerprint($idx) {
    $k = Get-Random -Minimum 0 -Maximum $models.Count
    $hex = Hex16
    (& $lc modify --index $idx --resolution 720,1280,320 --cpu 4 --memory 4096 --manufacturer $mans[$k] --model $models[$k] `
        --imei auto --imsi auto --simserial auto --androidid $hex --mac auto --autorotate 0 --root 1) | Out-Null
    return "$($mans[$k])/$($models[$k]) aid=$hex"
}
function BootTask($idx) {
    $xml = (Get-Content 'C:\px-signup\ld2boot.xml' -Raw) -replace '<Arguments>.*?</Arguments>', ('<Arguments>launch --index ' + $idx + '</Arguments>')
    Set-Content "C:\px-signup\lds$idx.xml" $xml -Encoding Unicode
    (& schtasks /create /tn "lds$idx" /xml "C:\px-signup\lds$idx.xml" /f) | Out-Null
    (& schtasks /run /tn "lds$idx") | Out-Null
}
function WaitAdb($idx, $maxSec = 300) {
    $dev = '127.0.0.1:' + (5555 + 2 * $idx)
    $t0 = Get-Date
    while (((Get-Date) - $t0).TotalSeconds -lt $maxSec) {
        (& $a connect $dev) | Out-Null
        if ((((& $a devices) -join ' ') -match ([regex]::Escape($dev) + '\s+device'))) { return $true }
        Start-Sleep -Seconds 8
    }
    return $false
}
function Recycle($idx) {
    (& $lc quit --index $idx) | Out-Null
    Start-Sleep -Seconds 4
    foreach ($p in (Get-CimInstance Win32_Process -Filter "Name='Ld9BoxHeadless.exe'" -ErrorAction SilentlyContinue)) {
        if ($p.CommandLine -match "leidian$idx\b") { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
    }
    Start-Sleep -Seconds 3
    $fp = Fingerprint $idx
    BootTask $idx
    $ok = WaitAdb $idx 300
    return "$fp adb=$ok"
}

# ensure the slot device exists (clone of the proven base) and relays are alive
$map = Map
if (-not $map.ContainsKey($name)) {
    (& $lc copy --name $name --from 2) | Out-Null
    Start-Sleep -Seconds 6
    $map = Map
}
$idx = $map[$name]
if (-not $idx) { L ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ",$Slot,$name,-,BOOTSTRAP_FAIL,-,-"); exit 1 }
& $lc quit --index $idx | Out-Null
Start-Sleep -Seconds 3
$fpMsg = Fingerprint $idx
BootTask $idx
if (-not (WaitAdb $idx 360)) { L ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ",$Slot,$name,$idx,ADB_FAIL,-,-,$fpMsg"); exit 1 }

$ip = (& C:\Windows\System32\curl.exe -s --max-time 15 -x ("http://127.0.0.1:" + $port) https://api.ipify.org) -join ''
if (-not $ip) {
    Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\relay_aw.py', '--port', $port, '--line', $Slot, '--up', 'eu-1.nettify.xyz:8080', '--session', ('s' + $Slot) -WindowStyle Hidden | Out-Null
    Start-Sleep -Seconds 6
    $ip = (& C:\Windows\System32\curl.exe -s --max-time 20 -x ("http://127.0.0.1:" + $port) https://api.ipify.org) -join ''
}
L ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ",$Slot,$name,$idx,READY,-,$ip,$fpMsg")

$n = 1
while ((Get-Date) -lt $end -and -not (Test-Path 'C:\px-signup\STOP_LOOP')) {
    $sess = (($Slot + $n - 2) % 11) + 1
    $u = 'ldl' + (Get-Random -Minimum 1000000 -Maximum 9999999)
    $pw = 'Pz' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'aN'
    $lg = "C:\px-signup\ld_signup_$idx.log"
    Remove-Item $lg -Force -ErrorAction SilentlyContinue
    $t0 = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File 'C:\px-signup\pt_land2.ps1' -U $u -P $pw -Idx $idx -Port $port -Sess $sess | Out-Null
    $tail = ((Get-Content $lg -Tail 14) -join ' ')
    $status = 'FAIL'
    if ($tail -match 'VERIFIED_IN_API') { $status = 'VERIFIED' }
    elseif ($tail -match 'API_MISS') { $status = 'CREATED_UNVERIFIED' }
    elseif ($tail -match 'RELAY_DEAD') { $status = 'RELAY_FAIL' }
    L ("$t0,$Slot,$name,$idx,$status,$u,$ip,sess=$sess n=$n")
    $ip = (& C:\Windows\System32\curl.exe -s --max-time 15 -x ("http://127.0.0.1:" + $port) https://api.ipify.org) -join ''
    if ($n % 3 -eq 0) {
        $r = Recycle $idx
        L ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ",$Slot,$name,$idx,REFINGERPRINT,-,$ip,$r")
        $map = Map; if ($map.ContainsKey($name)) { $idx = $map[$name] }
    }
    $n++
}
L ((Get-Date).ToString('yyyy-MM-dd HH:mm:ss') + ",$Slot,$name,$idx,SLOT_DONE,-,-,attempts=$($n-1)")
