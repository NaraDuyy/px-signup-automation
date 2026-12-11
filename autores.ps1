$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$i = 20
& $ld quit --index $i 2>&1 | Out-Null
Start-Sleep -Seconds 10
& $ld modify --index $i --resolution auto 2>&1 | ForEach-Object { "mod_out=$_" }
Start-Sleep -Seconds 3
$cfg = Get-Content "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config" -Raw
"cfg_res=" + [regex]::Match($cfg, '"advancedSettings\.resolution"\s*:\s*"([^"]*)"').Groups[1].Value
"cfg_dpi=" + [regex]::Match($cfg, '"advancedSettings\.resolutionDpi"\s*:\s*"([^"]*)"').Groups[1].Value
"cfg_w=" + [regex]::Match($cfg, '"basicSettings\.width"\s*:\s*"?(\d*)"?').Groups[1].Value
"cfg_h=" + [regex]::Match($cfg, '"basicSettings\.height"\s*:\s*"?(\d*)"?').Groups[1].Value
Set-Content 'C:\px-signup\instances.txt' -Value $i -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$p1 = 5555 + 2 * $i
$ok = $false
for ($t = 0; $t -lt 24; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect "127.0.0.1:$p1" 2>&1 | Out-Null
    if ((((& $adm -s "127.0.0.1:$p1" shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $ok = $true; break }
}
"boot=$ok"
if ($ok) {
    "wm=" + (((& $adm -s "127.0.0.1:$p1" shell wm size 2>&1) -join ' ').Trim())
    "density=" + (((& $adm -s "127.0.0.1:$p1" shell wm density 2>&1) -join ' ').Trim())
    & $adm -s "127.0.0.1:$p1" shell pm clear com.roblox.client 2>&1 | Out-Null
    Start-Sleep -Seconds 3
    & $adm -s "127.0.0.1:$p1" shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Start-Sleep -Seconds 40
    & $adm -s "127.0.0.1:$p1" shell screencap -p /sdcard/r.png 2>&1 | Out-Null
    & $adm -s "127.0.0.1:$p1" pull /sdcard/r.png "C:\px-signup\shots\auto$i.png" 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\auto$i.png")
    "png=" + $img.Width + "x" + $img.Height
    $img.Dispose()
}
