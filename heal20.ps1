# heal20.ps1 - 24/7 self-heal for the 20-instance capcha-solver fleet (hoang10).
# Run every 5 min via /it task heal20 (needs interactive session for ldconsole).
# 1) reconnects lost adb TCP serials, 2) reboots/launches emulator after 2 failed ticks,
# 3) respawns all workers when count < 20 (throttled 10 min), 4) refills VPN pool if small.
$ErrorActionPreference = 'SilentlyContinue'
$ADB = 'C:\px-signup\platform-tools\adb.exe'
$LDC = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$LOG = 'C:\px-signup\heal20.log'
$STATE = 'C:\px-signup\heal20_state.txt'
$WLAST = 'C:\px-signup\heal20_wlast.txt'
$ts = Get-Date -Format 'MM-dd HH:mm:ss'

$fail = @{}
if (Test-Path $STATE) { foreach ($l in Get-Content $STATE) { if ($l -match '^(.+)=(\d+)$') { $fail[$Matches[1]] = [int64]$Matches[2] } } }

& $ADB -P 5038 start-server | Out-Null

$dev = @{}
foreach ($l in (& $ADB -P 5038 devices)) { if ($l -match '^(127\.0\.0\.1:\d+)\s+(\S+)') { $dev[$Matches[1]] = $Matches[2] } }

$now = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$fixed = @(); $repair = @()
for ($i = 0; $i -lt 20; $i++) {
  $s = '127.0.0.1:' + (5555 + 2 * $i)
  if ($dev[$s] -eq 'device') { $fail.Remove($s); continue }
  & $ADB -P 5038 connect $s | Out-Null
  Start-Sleep -Milliseconds 1200
  $stt = ((& $ADB -P 5038 -s $s get-state 2>&1) -join ' ').Trim()
  if ($stt -eq 'device') { $fixed += $s.Split(':')[1]; $fail.Remove($s); continue }
  if ($fail.ContainsKey($s) -and ($now - $fail[$s]) -ge 240) {
    & $LDC reboot --index $i | Out-Null
    & $LDC launch --index $i | Out-Null
    $repair += ('' + $i + ':' + (5555 + 2 * $i))
    $fail[$s] = $now
  } elseif (-not $fail.ContainsKey($s)) {
    $fail[$s] = $now
  }
}
($fail.GetEnumerator() | ForEach-Object { $_.Key + '=' + $_.Value }) | Set-Content $STATE -Encoding ascii

$dev2 = @{}
foreach ($l in (& $ADB -P 5038 devices)) { if ($l -match '^(127\.0\.0\.1:\d+)\s+(\S+)') { $dev2[$Matches[1]] = $Matches[2] } }
$ndev = @($dev2.Values | Where-Object { $_ -eq 'device' }).Count

$py = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'autojoin\.py' })
$w = $py.Count
$wact = ''
if ($w -lt 20) {
  $lastw = [int64]0
  if (Test-Path $WLAST) { $lastw = [int64](Get-Content $WLAST | Select-Object -First 1) }
  if (($now - $lastw) -ge 600) {
    schtasks /run /tn startw10 | Out-Null
    Set-Content $WLAST $now -Encoding ascii
    $wact = '->startw10'
  } else { $wact = 'throttled' }
}

$pool = 0
$mf = 'C:\px-signup\vpn\pool\manifest.txt'
if (Test-Path $mf) { $pool = @(Get-Content $mf).Count }
$pact = ''
if ($pool -lt 150) { schtasks /run /tn vpn-pool-refill | Out-Null; $pact = '->refill' }

$stAge = -1
$sf = 'C:\px-signup\autojoin_state.json'
if (Test-Path $sf) { $stAge = [int]((Get-Date) - (Get-Item $sf).LastWriteTime).TotalMinutes }

# state guard: rebuild a zero-filled / corrupt autojoin_state.json from autojoin_results.jsonl
# (2026-12-19 host reset zero-filled the state -> every worker died at startup for 10 h)
$sg = ''
try { $sg = (& 'C:\Program Files\Python313\python.exe' C:\px-signup\state_guard.py 2>&1 | Out-String).Trim() } catch {}

# leaked-claim sweeper (worker died between claim+record) + tunnel health guard
# (dead tunnel / exit == host IP / duplicate exits -> rotate up to 1 device through rot_one.py)
$cc = ''
try { $cc = (& 'C:\Program Files\Python313\python.exe' C:\px-signup\claim_clean_retry.py 2>&1 | Out-String).Trim() } catch {}
try { & 'C:\Program Files\Python313\python.exe' C:\px-signup\ipguard.py 2>&1 | Out-Null } catch {}
$igline = '-'
if (Test-Path 'C:\px-signup\ipguard.txt') { $igline = (Get-Content 'C:\px-signup\ipguard.txt' -TotalCount 1) }

($ts + ' dev=' + $ndev + '/20 fixed=' + ($fixed -join ',') + ' repair=' + ($repair -join ',') + ' workers=' + $w + $wact + ' pool=' + $pool + $pact + ' stAge=' + $stAge + 'm sg=' + $sg + ' cc=' + $cc + ' ig=' + $igline) | Out-File $LOG -Append -Encoding ascii
