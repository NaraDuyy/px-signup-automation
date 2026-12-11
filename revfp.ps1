param([int]$Index = 2, [string]$Imei = '', [string]$Mac = '')
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$lock = 'C:\px-signup\fp.lock'
$got = $false
for ($i = 0; $i -lt 90; $i++) {
    try { New-Item -ItemType File -Path $lock -ErrorAction Stop | Out-Null; $got = $true; break }
    catch { Start-Sleep -Seconds 5 }
}
if (-not $got) { "revfp lock_timeout"; exit 1 }
try {
    & $ld quit --index $Index 2>&1 | Out-Null
    Start-Sleep -Seconds 8
    if ($Imei -ne '') { & $ld modify --index $Index --imei $Imei --mac $Mac 2>&1 | Out-Null }
    & $ld rename --index $Index --rename ("rb" + $Index) 2>&1 | Out-Null
    Set-Content 'C:\px-signup\instances.txt' -Value $Index -Encoding ASCII
    & schtasks /end /tn px_cycle 2>&1 | Out-Null
    Start-Sleep -Seconds 3
    & schtasks /run /tn px_cycle 2>&1 | Out-Null
    $port = 5555 + (2 * $Index)
    $ok = $false
    for ($t = 0; $t -lt 42; $t++) {
        Start-Sleep -Seconds 10
        & $adm connect ("127.0.0.1:" + $port) 2>&1 | Out-Null
        $b = ((& $adm -s ("127.0.0.1:" + $port) shell getprop sys.boot_completed 2>&1) -join '').Trim()
        if ($b -eq '1') { $ok = $true; break }
    }
    "revfp idx=$Index imei_set=$Imei boot=$ok port=$port"
} finally {
    Remove-Item $lock -Force -ErrorAction SilentlyContinue
}
