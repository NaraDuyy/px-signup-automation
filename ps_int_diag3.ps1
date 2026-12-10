$out = 'C:\px-signup\int_diag3.txt'
$lines = @()
$lines += '--- present-only devices ---'
$lines += (Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.Class -in @('Mouse', 'Keyboard', 'HIDClass', 'System') -and ($_.FriendlyName -match 'mouse|keyboard|HID|i8042|PS/2|VMware') } | ForEach-Object { "class=" + $_.Class + " status=" + $_.Status + " name=" + $_.FriendlyName + " inst=" + $_.InstanceId })
$lines += '--- pointing devices ---'
$lines += (Get-CimInstance Win32_PointingDevice -ErrorAction SilentlyContinue | ForEach-Object { "name=" + $_.Name + " status=" + $_.Status + " pnp=" + $_.PNPDeviceID + " hw=" + $_.HardwareType })
$lines += '--- keyboards ---'
$lines += (Get-CimInstance Win32_Keyboard -ErrorAction SilentlyContinue | ForEach-Object { "name=" + $_.Name + " status=" + $_.Status + " pnp=" + $_.PNPDeviceID })
$lines += '--- i8042 service ---'
$k = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\i8042prt' -ErrorAction SilentlyContinue
if ($k) { $lines += ("i8042prt Start=" + $k.Start + " Img=" + $k.ImagePath) } else { $lines += 'i8042prt MISSING' }
$lines += '--- vmmouse/vmusb present? ---'
$lines += (Get-Service -Name 'vmmouse', 'VMUSBArbService', 'VMTools' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + "=" + $_.Status })
$lines += '--- sessions ---'
$lines += (query session 2>&1)
$lines | Out-File $out -Encoding ascii
