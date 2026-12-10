$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\vg2.txt'
$lines = @()
$exe = 'C:\px-signup\ViGEmBus.exe'
$p = Start-Process -FilePath $exe -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/SP-','/LOG=C:\px-signup\vg_inst.log' -Wait -PassThru
$lines += "inno_exit=" + $p.ExitCode
Start-Sleep -Seconds 8
$lines += "--- sc"
$lines += (sc.exe query ViGEmBus 2>&1 | Out-String)
$lines += "--- files"
$lines += (Get-ChildItem 'C:\Program Files\Nefarius Software Solutions' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 12 FullName | Out-String)
$lines += "--- pnp"
$lines += (Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.FriendlyName -match 'ViGEm|Gamepad|XBOX|Controller' } | Select-Object Status, Class, FriendlyName | Format-Table -AutoSize | Out-String)
if (Test-Path 'C:\px-signup\vg_inst.log') {
    $lines += "--- log tail"
    $lines += (Get-Content 'C:\px-signup\vg_inst.log' -Tail 25 | Out-String)
}
$lines | Out-File $out -Encoding ascii
