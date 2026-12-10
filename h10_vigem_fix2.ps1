$ErrorActionPreference = 'Continue'
$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

$keys = @(
  'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
  'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$prod = $null
foreach ($k in $keys) {
  $hit = Get-ItemProperty $k -EA 0 | Where-Object { $_.DisplayName -like '*ViGEm*' }
  if ($hit) { $prod = $hit; break }
}
if ($prod) {
  L ("found: " + $prod.DisplayName + " code=" + $prod.PSChildName + " ver=" + $prod.DisplayVersion)
  $u = Start-Process msiexec.exe -ArgumentList '/x', $prod.PSChildName, '/qn', '/norestart' -Wait -PassThru
  L ("uninstall_exit=" + $u.ExitCode)
  Start-Sleep -Seconds 4
} else {
  L 'no-uninstall-entry'
}

$i = Start-Process msiexec.exe -ArgumentList '/i','C:\px-signup\ViGEmBusSetup_x64.msi','/qn','/norestart' -Wait -PassThru
L ("install_exit=" + $i.ExitCode)
Start-Sleep -Seconds 6

$d = Get-PnpDevice -EA 0 | Where-Object { $_.InstanceId -like 'ROOT\SYSTEM\0001*' -or $_.FriendlyName -like '*Nefarius*' }
if ($d) { foreach ($x in $d) { L ("dev: " + $x.Status + " | " + $x.FriendlyName + " | " + $x.InstanceId) } } else { L 'dev: none' }
L ("svc: " + ((sc.exe query ViGEmBus 2>&1 | Select-String 'STATE') | Out-String).Trim())

$pad = & 'C:\Program Files\Python313\python.exe' -c "import vgamepad as vg; p=vg.VX360Gamepad(); print('pad-ok')" 2>&1
L ("padtest=" + (($pad | Out-String).Trim() -replace "`r`n", ' '))

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\vigem_fix2.txt' -Encoding UTF8
