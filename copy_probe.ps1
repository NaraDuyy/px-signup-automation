$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $ld quit --index 3 2>&1 | Out-Null
Start-Sleep -Seconds 10
$o = & $ld copy --name ct1 --from 3 2>&1
"copy=" + (($o -join ' ').Trim()) + " rc=$LASTEXITCODE"
Start-Sleep -Seconds 5
$list = & $ld list2 2>&1
$idx = $null
foreach ($row in $list) {
    if ($row -match 'ct1') { $idx = [int]($row -split ',')[0]; "row=" + $row.Trim() }
}
if ($null -eq $idx) { "clone_not_found"; exit 1 }
"idx=$idx"
$p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$idx.config"
if (Test-Path $p) {
    $raw = Get-Content $p -Raw
    if ($raw -notmatch 'basicSettings\.adbDebug') {
        $raw = $raw.TrimEnd().TrimEnd('}').TrimEnd() + ', "basicSettings.adbDebug": 1' + "`r`n}"
        Set-Content $p -Value $raw -Encoding ASCII
        "adbdebug_patched"
    } else { "adbdebug_present" }
    "cfg_model=" + ([regex]::Match($raw, '"propertySettings\.phoneModel"\s*:\s*"([^"]*)"').Groups[1].Value)
}
Set-Content 'C:\px-signup\instances.txt' -Value $idx -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$port = 5555 + 2 * $idx
$d = "127.0.0.1:$port"
$ok = $false
for ($t = 0; $t -lt 30; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    if ((((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $ok = $true; break }
}
"boot=$ok port=$port"
if ($ok) {
    "dpi=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    "disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
    & $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Start-Sleep -Seconds 32
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png "C:\px-signup\shots\ct1.png" 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\ct1.png")
    "png=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
