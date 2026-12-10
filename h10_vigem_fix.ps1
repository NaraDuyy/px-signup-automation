$ErrorActionPreference = 'Continue'
$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

$dev = Get-PnpDevice -EA 0 | Where-Object { $_.InstanceId -like 'ROOT\SYSTEM\0001*' }
foreach ($d in $dev) {
  L ("before: " + $d.Status + " " + $d.InstanceId)
  $r = pnputil /remove-device $d.InstanceId 2>&1
  L ("remove-device: " + (($r | Out-String).Trim() -replace "`r`n", ' '))
}

$p = Start-Process -FilePath msiexec.exe -ArgumentList '/i','C:\px-signup\ViGEmBusSetup_x64.msi','/qn','/norestart' -Wait -PassThru
L ("msiexec_exit=" + $p.ExitCode)

Start-Sleep -Seconds 5
$r2 = pnputil /scan-devices 2>&1
L ("scan: " + (($r2 | Out-String).Trim() -replace "`r`n", ' '))
Start-Sleep -Seconds 3

foreach ($d in (Get-PnpDevice -EA 0 | Where-Object { $_.InstanceId -like 'ROOT\SYSTEM\0001*' })) {
  L ("after: " + $d.Status + " | " + $d.FriendlyName)
}

$pad = & 'C:\Program Files\Python313\python.exe' -c "import vgamepad as vg; p=vg.VX360Gamepad(); print('pad-ok')" 2>&1
L ("padtest=" + (($pad | Out-String).Trim() -replace "`r`n", ' '))

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\vigem_fix.txt' -Encoding UTF8
