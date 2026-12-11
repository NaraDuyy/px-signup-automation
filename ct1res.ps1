$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$i = 30
$d = '127.0.0.1:5615'
& $ld quit --index $i 2>&1 | Out-Null
Start-Sleep -Seconds 10
$o = & $ld modify --index $i --resolution 720,1280,320 2>&1
"modify_out_len=" + (($o -join ' ').Trim()).Length + " rc=$LASTEXITCODE"
$raw = Get-Content "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config" -Raw
"cfg_res=" + ([regex]::Match($raw, '"advancedSettings\.resolution"\s*:\s*\{\s*"width"\s*:\s*(\d+)\s*,\s*"height"\s*:\s*(\d+)').Value)
Set-Content 'C:\px-signup\instances.txt' -Value $i -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$ok = $false
for ($t = 0; $t -lt 30; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    if ((((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $ok = $true; break }
}
"boot=$ok"
if ($ok) {
    "disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
    & $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Start-Sleep -Seconds 32
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png 'C:\px-signup\shots\ct1b.png' 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile('C:\px-signup\shots\ct1b.png')
    "png=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
