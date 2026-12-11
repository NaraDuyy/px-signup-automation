$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
"list2_before=" + (((& $ld list2 2>&1) | Measure-Object).Count)
& $ld add --name tst40 2>&1 | ForEach-Object { "add_out=$_" }
Start-Sleep -Seconds 3
$rows = & $ld list2 2>&1
$idx = $null
foreach ($r in $rows) {
    if ($r -match 'tst40') {
        $f = $r -split ','
        $idx = [int]$f[0]
    }
}
"new_idx=$idx"
if ($idx -ne $null) {
    $cfg = "C:\LDPlayer\LDPlayer9\vms\config\leidian$idx.config"
    if (Test-Path $cfg) {
        $raw = Get-Content $cfg -Raw
        if ($raw -notmatch 'basicSettings\.adbDebug') {
            $raw = $raw.TrimEnd().TrimEnd('}').TrimEnd() + ', "basicSettings.adbDebug": 1' + "`r`n}"
            Set-Content $cfg -Value $raw -Encoding ASCII
            "adbdebug=patched"
        } else { "adbdebug=present" }
        "cfg_has_res=" + ([bool]($raw -match 'resolution'))
        "cfg_model=" + ([regex]::Match($raw, '"propertySettings\.phoneModel"\s*:\s*"([^"]*)"').Groups[1].Value)
    }
    Set-Content 'C:\px-signup\instances.txt' -Value $idx -Encoding ASCII
    & schtasks /end /tn px_cycle 2>&1 | Out-Null
    Start-Sleep -Seconds 2
    & schtasks /run /tn px_cycle 2>&1 | Out-Null
    $p1 = 5555 + 2 * $idx
    $ok = $false
    for ($t = 0; $t -lt 24; $t++) {
        Start-Sleep -Seconds 10
        & $adm connect "127.0.0.1:$p1" 2>&1 | Out-Null
        $b = ((& $adm -s "127.0.0.1:$p1" shell getprop sys.boot_completed 2>&1) -join '').Trim()
        if ($b -eq '1') { $ok = $true; break }
    }
    "boot=$ok port=$p1"
    if ($ok) {
        "dpi=" + (((& $adm -s "127.0.0.1:$p1" shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
        "wm=" + (((& $adm -s "127.0.0.1:$p1" shell wm size 2>&1) -join ' ').Trim())
        & $adm -s "127.0.0.1:$p1" shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
        Start-Sleep -Seconds 30
        & $adm -s "127.0.0.1:$p1" shell screencap -p /sdcard/a.png 2>&1 | Out-Null
        & $adm -s "127.0.0.1:$p1" pull /sdcard/a.png "C:\px-signup\shots\a$idx.png" 2>&1 | Out-Null
        Add-Type -AssemblyName System.Drawing
        $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\a$idx.png")
        "png=" + $img.Width + "x" + $img.Height
        $img.Dispose()
    }
}
