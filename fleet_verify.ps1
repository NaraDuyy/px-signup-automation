$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
Add-Type -AssemblyName System.Drawing
$out = @()
foreach ($i in $slots) {
    $port = 5555 + (2 * $i)
    $dev = "127.0.0.1:$port"
    & $adm connect $dev 2>&1 | Out-Null
    $b = ((& $adm -s $dev shell getprop sys.boot_completed 2>&1) -join '').Trim()
    if ($b -ne '1') { $out += ('idx=' + $i + ' port=' + $port + ' boot=0'); continue }
    $dd = (& $adm -s $dev shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
    $mm = [regex]::Match([string]$dd, 'app (\d+) x (\d+)')
    $rosf = ((& $adm -s $dev shell getprop ro.sf.lcd_density 2>&1) -join '').Trim()
    $pk = ((& $adm -s $dev shell "pm list packages com.roblox.client" 2>&1) -join '').Trim()
    $has = if ($pk -match 'roblox') { 'Y' } else { 'N' }
    $out += ('idx=' + $i + ' port=' + $port + ' boot=1 app=' + $mm.Groups[1].Value + 'x' + $mm.Groups[2].Value + ' dpi=' + $rosf + ' roblox=' + $has)
}
Set-Content 'C:\px-signup\fleet_v.txt' -Value ($out -join "`r`n") -Encoding ASCII
$out
