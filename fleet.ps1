param(
    [int]$Tabs = 3,
    [int]$PerTab = 1,
    [string]$Up = '',
    [string]$Apk = 'C:\px-signup\roblox_full.apk',
    [int]$RelayBase = 18080,
    [int]$BootWaitMin = 12,
    [switch]$NoProvision
)
$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$log = 'C:\px-signup\fleet.log'
$manifest = 'C:\px-signup\tabs.txt'
function F($m) { $t = (Get-Date).ToString('HH:mm:ss'); Add-Content $log "$t $m"; Write-Output "  $t $m" }
function InstList { $h = @{}; $m = -1; foreach ($ln in (& $ld list2)) { if ($ln -match '^(\d+),') { $i = [int]$matches[1]; if ($i -lt 90000) { if ($i -gt $m) { $m = $i } } } }; return $m }
function Booted($port) {
    & $adm connect ("127.0.0.1:" + $port) 2>&1 | Out-Null
    $b = ((& $adm -s ("127.0.0.1:" + $port) shell getprop sys.boot_completed 2>&1) -join '').Trim()
    return ($b -eq '1')
}

F "=== fleet start tabs=$Tabs perTab=$PerTab up=$Up ==="

# 1) resolve or create instance slots
$slots = @()
if (Test-Path $manifest) { $slots = @(Get-Content $manifest | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [int]$_ }) }
$slots = @($slots | Select-Object -First $Tabs)
$maxIdx = InstList
F "existing_slots=$($slots -join ',') max_idx=$maxIdx"
if ($slots.Count -lt $Tabs) {
    foreach ($s in $slots) { & $ld quit --index $s 2>&1 | Out-Null }
    Start-Sleep -Seconds 10
    F "sources_stopped"
}
while ($slots.Count -lt $Tabs) {
    $k = $slots.Count + 1
    $nm = "tab$k"
    $before = InstList
    $null = & $ld copy --name $nm --from 2 2>&1
    Start-Sleep -Seconds 3
    $idx = -1
    foreach ($ln in (& $ld list2)) { if ($ln -match ("^(\d+)," + $nm + ",")) { $idx = [int]$matches[1] } }
    if ($idx -lt 0) { F "create_failed $nm"; break }
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$idx.config"
    & $ld modify --index $idx --imei auto --mac auto 2>&1 | Out-Null
    if (Test-Path $cfg) {
        $j = Get-Content $cfg -Raw
        if ($j -notmatch '"basicSettings\.adbDebug"') {
            $j = [regex]::Replace($j, '\{', '{"basicSettings.adbDebug": 1,', 1)
        }
        $newAid = -join (1..16 | ForEach-Object { '0123456789abcdef'[(Get-Random -Maximum 16)] })
        $j = [regex]::Replace($j, '("propertySettings\.phoneAndroidId"\s*:\s*")[^"]*(")', ('${1}' + $newAid + '${2}'))
        Set-Content $cfg -Value $j -Encoding ASCII -NoNewline
    }
    & $ld modify --index $idx --resolution 720,1280 --cpu 1 --memory 1536 2>&1 | Out-Null
    & $ld rename --index $idx --rename $nm 2>&1 | Out-Null
    $slots += $idx
    F "created idx=$idx name=$nm"
}
Set-Content $manifest ($slots -join "`r`n") -Encoding ASCII
F "slots=$($slots -join ',')"

# 2) launch everything through the interactive task (avoids ACPI S5)
Set-Content 'C:\px-signup\instances.txt' -Value ($slots -join "`r`n") -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 3
& schtasks /run /tn px_cycle 2>&1 | Out-Null
F "launch_task_run slots=$($slots.Count)"

# 3) wait for boot on all ports
$portOf = @{}
foreach ($s in $slots) { $portOf[$s] = 5555 + (2 * $s) }
$deadline = (Get-Date).AddMinutes($BootWaitMin)
$bootMap = @{}
while ((Get-Date) -lt $deadline) {
    $all = $true
    foreach ($s in $slots) {
        if ($bootMap[$s]) { continue }
        if (Booted $portOf[$s]) { $bootMap[$s] = $true; F "boot_ok idx=$s port=$($portOf[$s])" } else { $all = $false }
    }
    if ($all) { break }
    Start-Sleep -Seconds 15
}
$booted = @($slots | Where-Object { $bootMap[$_] })
F "booted=$($booted.Count)/$($slots.Count) -> $($booted -join ',')"
if ($booted.Count -eq 0) { F "no_boot_exit"; exit 1 }

# 4) provision (size, density, apk) in parallel
if (-not $NoProvision) {
    $jobs = @()
    foreach ($s in $booted) {
        $dev = "127.0.0.1:" + $portOf[$s]
        $jobs += Start-Job -ScriptBlock {
            param($adm, $dev, $apk)
            $o = @()
            $o += ((& $adm -s $dev shell wm size 720x1280 2>&1) -join ' ')
            $o += ((& $adm -s $dev shell wm density 320 2>&1) -join ' ')
            $o += ((& $adm -s $dev shell pm disable-user com.android.coreservice 2>&1) -join ' ')
            $vn = ((& $adm -s $dev shell dumpsys package com.roblox.client 2>&1) | Select-String 'versionName=' | Select-Object -First 1)
            if (-not $vn) {
                $o += ((& $adm -s $dev install -r -i com.android.vending $apk 2>&1) -join ' ')
            } else { $o += 'apk_present' }
            $v2 = ((& $adm -s $dev shell dumpsys package com.roblox.client 2>&1) | Select-String 'versionName=' | Select-Object -First 1)
            $o += "ver=$v2"
            return ($o -join ' | ')
        } -ArgumentList $adm, $dev, $Apk
    }
    $jobs | Wait-Job -Timeout 900 | Out-Null
    foreach ($j in $jobs) {
        $r = Receive-Job $j
        $id = $j.Id
        Remove-Job $j -Force
        F "prov job=$id $r"
    }
}

# 5) fire one batch runner per tab
$procs = @()
$i = 0
foreach ($s in $booted) {
    $rp = $RelayBase + $i
    $sess = 't' + ($s)
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', 'C:\px-signup\run_batch4.ps1', '-Adb', "127.0.0.1:$($portOf[$s])", '-Port', "$rp", '-Sess', $sess, '-Count', "$PerTab", '-Rotate', '-Idx', "$s", '-ResetEvery', '999')
    if ($Up -ne '') { $argList += @('-Up', $Up) }
    $lf = "C:\px-signup\batch_$rp.log"
    if (Test-Path $lf) { Move-Item $lf ("C:\px-signup\batch_$rp.prev.log") -Force }
    Remove-Item "C:\px-signup\tab_$s.out" -Force -ErrorAction SilentlyContinue
    $pr = Start-Process -FilePath 'powershell.exe' -ArgumentList $argList -RedirectStandardOutput "C:\px-signup\tab_$s.out" -RedirectStandardError "C:\px-signup\tab_${s}_err.out" -WindowStyle Hidden -PassThru
    F "spawn idx=$s adb=$($portOf[$s]) relay=$rp sess=$sess pid=$($pr.Id)"
    $procs += [pscustomobject]@{ idx = $s; port = $rp }
    $i++
    Start-Sleep -Seconds 8
}

# 6) wait for completion, then aggregate
$deadline = (Get-Date).AddMinutes(10 + ($PerTab * 6))
while ((Get-Date) -lt $deadline) {
    $done = 0
    foreach ($p in $procs) {
        $lf = "C:\px-signup\batch_$($p.port).log"
        if ((Test-Path $lf) -and ((Get-Content $lf -Tail 1) -match 'BATCH_COMPLETE')) { $done++ }
    }
    if ($done -eq $procs.Count) { break }
    Start-Sleep -Seconds 20
}
$okT = 0; $failT = 0
foreach ($p in $procs) {
    $lf = "C:\px-signup\batch_$($p.port).log"
    if (Test-Path $lf) {
        $okT += (Select-String -Path $lf -Pattern 'rc=0').Count
        $failT += (Select-String -Path $lf -Pattern 'rc=[1-9]').Count
    }
}
F "FLEET_DONE tabs=$($procs.Count) ok=$okT fail=$failT"
"ok=$okT fail=$failT tabs=$($procs.Count)"
