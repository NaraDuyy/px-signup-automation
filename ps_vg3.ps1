$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\vg3.txt'
$lines = @()
$msi = 'C:\px-signup\ViGEmBusSetup_x64.msi'
$lines += "exists=" + (Test-Path $msi)
$log = 'C:\px-signup\vg_msi.log'
$p = Start-Process -FilePath 'msiexec.exe' -ArgumentList '/i',('"' + $msi + '"'),'/qn','/norestart','/l*v',('"' + $log + '"') -Wait -PassThru
$lines += "msi_exit=" + $p.ExitCode
Start-Sleep -Seconds 5
$lines += "--- sc ViGEmBus"
$lines += (sc.exe query ViGEmBus 2>&1 | Out-String)
$lines += "--- pnp match"
$lines += (Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.FriendlyName -match 'ViGEm|Virtual Gamepad|Nefarius' } | Select-Object Status, Class, FriendlyName, InstanceId | Format-List | Out-String)
$lines += "--- files"
$lines += (Get-ChildItem 'C:\Program Files\Nefarius Software Solutions' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 15 FullName | Out-String)
if (Test-Path $log) {
    $lines += "--- msi log errors"
    $lines += (Select-String -Path $log -Pattern 'Error|failed|Return value 3' -ErrorAction SilentlyContinue | Select-Object -Last 12 | ForEach-Object { $_.Line } | Out-String)
}
$lines | Out-File $out -Encoding ascii
