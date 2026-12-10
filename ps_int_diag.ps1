$out = 'C:\px-signup\int_diag.txt'
$lines = @()
$lines += '--- Win32_SystemDriver ---'
Get-CimInstance Win32_SystemDriver -Filter "Name='keyboard' OR Name='mouse'" | ForEach-Object {
    $lines += ("name=" + $_.Name + " state=" + $_.State + " status=" + $_.Status + " started=" + $_.Started + " path=" + $_.PathName)
}
$lines += '--- services reg ---'
foreach ($n in @('keyboard', 'mouse')) {
    $k = Get-ItemProperty ("HKLM:\SYSTEM\CurrentControlSet\Services\" + $n) -ErrorAction SilentlyContinue
    if ($k) {
        $lines += ($n + ": Start=" + $k.Start + " Type=" + $k.Type + " Group=" + $k.Group + " Img=" + $k.ImagePath + " Display=" + $k.DisplayName)
    } else { $lines += ($n + ": MISSING") }
}
$lines += '--- class filters ---'
$kc = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4D36E96B-E325-11CE-BFC1-08002BE10318}' -ErrorAction SilentlyContinue
$lines += "kbd_upper=" + ($kc.UpperFilters -join ',')
$mc = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4D36E96F-E325-11CE-BFC1-08002BE10318}' -ErrorAction SilentlyContinue
$lines += "mouse_upper=" + ($mc.UpperFilters -join ',')
$lines += '--- driverquery ---'
$lines += (driverquery /v 2>&1 | Select-String -Pattern 'keyboard|mouse' | ForEach-Object { $_.Line })
$lines += '--- pnputil devices ---'
$lines += (pnputil /enum-devices /class Mouse 2>&1 | Select-Object -First 24)
$lines += (pnputil /enum-devices /class Keyboard 2>&1 | Select-Object -First 20)
$lines += '--- setupapi errors ---'
$lines += (Get-Content 'C:\Windows\INF\setupapi.dev.log' -Tail 120 -ErrorAction SilentlyContinue | Select-String -Pattern 'fail|error|keyboard|mouse|Interception' | Select-Object -Last 20 | ForEach-Object { $_.Line })
$lines | Out-File $out -Encoding ascii
