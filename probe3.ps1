$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
function Probe($i) {
    $d = "127.0.0.1:" + (5555 + 2 * $i)
    & $adm connect $d 2>&1 | Out-Null
    $b = ((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()
    if ($b -ne '1') { "idx$i NOT_RUNNING"; return }
    $o = & $adm -s $d shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1
    $m = [regex]::Match([string]$o, 'app (\d+) x (\d+).*rotation (\d+), density (\d+)')
    $dpi = ((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim()
    $model = ((& $adm -s $d shell getprop ro.product.model 2>&1) -join '').Trim()
    "idx$i app=$($m.Groups[1].Value)x$($m.Groups[2].Value) rot=$($m.Groups[3].Value) wmdpi=$($m.Groups[4].Value) ro.sf=$dpi model=$model"
    & $adm -s $d shell screencap -p /sdcard/p.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/p.png "C:\px-signup\shots\p$i.png" 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\p$i.png")
    "   png=" + $img.Width + "x" + $img.Height
    $img.Dispose()
}
Probe 3
Probe 12
Probe 13
