$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25)
$out = @()
foreach ($i in $slots) {
    $port = 5555 + (2 * $i)
    $dev = "127.0.0.1:$port"
    & $adm connect $dev 2>&1 | Out-Null
    $wms = ((& $adm -s $dev shell wm size 2>&1) -join ' ').Trim()
    $dd = (& $adm -s $dev shell dumpsys display 2>&1 | Where-Object { $_ -match 'mOverrideDisplayInfo' } | Select-Object -First 1)
    $rr = [regex]::Match([string]$dd, 'real (\d+) x (\d+)')
    $rot = [regex]::Match([string]$dd, 'rotation (\d+)')
    $out += ('idx=' + $i + ' ' + $wms + ' real=' + $rr.Groups[1].Value + 'x' + $rr.Groups[2].Value + ' rot=' + $rot.Groups[1].Value)
}
Set-Content 'C:\px-signup\fleet_panel.txt' -Value ($out -join "`r`n") -Encoding ASCII
$out
