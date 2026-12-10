$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\vg.txt'
$lines = @()
$exe = 'C:\px-signup\ViGEmBus.exe'
$lines += "exists=" + (Test-Path $exe)
$p = Start-Process -FilePath $exe -ArgumentList '/S' -Wait -PassThru
$lines += "install_exit=" + $p.ExitCode
Start-Sleep -Seconds 6
$lines += "--- sc query ViGEmBus"
$lines += (sc.exe query ViGEmBus 2>&1 | Out-String)
$lines += "--- pnp"
$lines += (Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.FriendlyName -match 'ViGEm|Virtual Gamepad|XBOX' } | Select-Object Status, Class, FriendlyName, InstanceId | Format-Table -AutoSize | Out-String)
$lines += "--- dlls"
$lines += (Get-ChildItem 'C:\Program Files\Nefarius Software Solutions' -Recurse -Filter '*.dll' -ErrorAction SilentlyContinue | Select-Object -First 10 FullName | Out-String)
$lines += "--- gamepad"
$lines += (Get-PnpDevice -Class 'XnaComposite','HIDClass' -PresentOnly -ErrorAction SilentlyContinue | Select-Object Status, Class, FriendlyName | Format-Table -AutoSize | Out-String)
$lines | Out-File $out -Encoding ascii
