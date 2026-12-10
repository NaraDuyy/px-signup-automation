$ErrorActionPreference = 'Continue'
$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

$r = Start-Process msiexec.exe -ArgumentList '/fa','C:\px-signup\ViGEmBusSetup_x64.msi','/qn','/norestart' -Wait -PassThru
L ("repair_exit=" + $r.ExitCode)
Start-Sleep -Seconds 6

$s = sc.exe start ViGEmBus 2>&1
L ("sc_start: " + (($s | Out-String).Trim() -replace "`r`n", ' '))
Start-Sleep -Seconds 3
L ("svc: " + ((sc.exe query ViGEmBus 2>&1 | Select-String 'STATE') | Out-String).Trim())

$d = Get-PnpDevice -EA 0 | Where-Object { $_.InstanceId -like 'ROOT\SYSTEM\0001*' -or $_.FriendlyName -like '*Nefarius*' -or $_.FriendlyName -like '*ViGEm*' }
if ($d) { foreach ($x in $d) { L ("dev: " + $x.Status + " | " + $x.FriendlyName + " | " + $x.InstanceId) } } else { L 'dev: none' }

$inf = Get-ChildItem 'C:\Windows\System32\DriverStore\FileRepository' -Filter 'vigembus*.inf' -Recurse -EA 0 | Select-Object -First 1
if ($inf) {
  L ("inf=" + $inf.FullName)
  $a = pnputil /add-driver $inf.FullName /install 2>&1
  L ("add-driver: " + (($a | Out-String).Trim() -replace "`r`n", ' '))
} else { L 'inf: none' }

Start-Sleep -Seconds 4
$pad = & 'C:\Program Files\Python313\python.exe' -c "import vgamepad as vg; p=vg.VX360Gamepad(); print('pad-ok')" 2>&1
L ("padtest=" + (($pad | Out-String).Trim() -replace "`r`n", ' '))

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\vigem_fix3.txt' -Encoding UTF8
