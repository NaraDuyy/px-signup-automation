param([int]$Index = 20, [string]$Res = '720,1280,320')
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$port = 5555 + (2 * $Index)
$d = "127.0.0.1:$port"
& $ld quit --index $Index 2>&1 | Out-Null
Start-Sleep -Seconds 6
$o = & $ld modify --index $Index --resolution $Res 2>&1
"modify_out=" + (($o -join ' ').Trim())
$p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$Index.config"
$j = Get-Content $p -Raw
foreach ($k in 'basicSettings.width', 'basicSettings.height', 'basicSettings.realWidth', 'basicSettings.realHeight') {
    $m = [regex]::Match($j, '"' + [regex]::Escape($k) + '"\s*:\s*([0-9]+)')
    if ($m.Success) { "$k=" + $m.Groups[1].Value }
}
& $ld rename --index $Index --rename ("tab" + ($Index - 11)) 2>&1 | Out-Null
Set-Content 'C:\px-signup\instances.txt' -Value $Index -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$ok = $false
for ($t = 0; $t -lt 30; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    $b = ((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()
    if ($b -eq '1') { $ok = $true; break }
}
"boot=$ok"
if ($ok) {
    "size=" + (((& $adm -s $d shell wm size 2>&1) -join ' ').Trim())
    "density=" + (((& $adm -s $d shell wm density 2>&1) -join ' ').Trim())
}
