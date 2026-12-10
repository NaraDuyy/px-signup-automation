$ErrorActionPreference = 'Continue'
$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

$msi = 'C:\px-signup\ViGEmBusSetup_x64.msi'
$wi = New-Object -ComObject WindowsInstaller.Installer
$db = $wi.GetType().InvokeMember('OpenDatabase', 'InvokeMethod', $null, $wi, @($msi, 0))
$v = $db.GetType().InvokeMember('OpenView', 'InvokeMethod', $null, $db, @("SELECT Property, Value FROM Property WHERE Property='ProductCode'"))
$v.GetType().InvokeMember('Execute', 'InvokeMethod', $null, $v, $null)
$rec = $v.GetType().InvokeMember('Fetch', 'InvokeMethod', $null, $v, $null)
$code = $rec.GetType().InvokeMember('StringData', 'GetProperty', $null, $rec, @(2))
L ("productcode=" + $code)

$u = Start-Process msiexec.exe -ArgumentList '/x', $code, '/qn', '/norestart' -Wait -PassThru
L ("uninstall_exit=" + $u.ExitCode)
Start-Sleep -Seconds 8

$svc = sc.exe query ViGEmBus 2>&1 | Out-String
L ("svc_after_uninstall=" + ($svc -replace "`r`n", ' ').Trim())
$dev = Get-PnpDevice -EA 0 | Where-Object { $_.FriendlyName -like '*Nefarius*' }
L ("dev_after_uninstall=" + (@($dev).Count))
$still = Test-Path 'C:\Windows\System32\drivers\ViGEmBus.sys'
L ("sysfile_present=" + $still)

$i2 = Start-Process msiexec.exe -ArgumentList '/i', $msi, '/qn', '/norestart' -Wait -PassThru
L ("install_exit=" + $i2.ExitCode)
Start-Sleep -Seconds 10

$d2 = Get-PnpDevice -EA 0 | Where-Object { $_.FriendlyName -like '*Nefarius*' -or $_.InstanceId -like 'ROOT\SYSTEM\0001*' }
if ($d2) { foreach ($x in $d2) { L ("dev: " + $x.Status + " | " + $x.FriendlyName + " | " + $x.InstanceId) } } else { L 'dev: none' }
L ("svc: " + ((sc.exe query ViGEmBus 2>&1 | Select-String 'STATE') | Out-String).Trim())

$pad = & 'C:\Program Files\Python313\python.exe' -c "import vgamepad as vg; p=vg.VX360Gamepad(); print('pad-ok')" 2>&1
L ("padtest=" + (($pad | Out-String).Trim() -replace "`r`n", ' '))

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\vigem_fix4.txt' -Encoding UTF8
