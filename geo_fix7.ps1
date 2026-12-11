param([int]$Index = 20)
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $ld quit --index $Index 2>&1 | Out-Null
Start-Sleep -Seconds 8
$o = & $ld modify --index $Index --resolution 720,1280,320 --autorotate 0 2>&1
"modify=" + (($o -join ' ').Trim()) + " rc=$LASTEXITCODE"
$p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$Index.config"
$raw = Get-Content $p -Raw
$m = [regex]::Match($raw, '"advancedSettings\.resolution"\s*:\s*\{[^}]*\}')
$m2 = [regex]::Match($raw, '"advancedSettings\.resolutionDpi"\s*:\s*\d+')
"cfg_res=" + $m.Value + " dpi=" + $m2.Value
Set-Content 'C:\px-signup\instances.txt' -Value $Index -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$d = "127.0.0.1:" + (5555 + 2 * $Index)
$ok = $false
for ($t = 0; $t -lt 28; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    if ((((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $ok = $true; break }
}
"boot=$ok"
if ($ok) {
    "wm=" + (((& $adm -s $d shell wm size 2>&1) -join ' ').Trim()) + " / " + (((& $adm -s $d shell wm density 2>&1) -join ' ').Trim())
    "disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
    & $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Start-Sleep -Seconds 30
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png "C:\px-signup\shots\geo20g.png" 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\geo20g.png")
    "png=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
