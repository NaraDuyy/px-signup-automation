$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

[UI3]::ClickVD(905, 320, 90)
Start-Sleep -Milliseconds 700

for ($i = 0; $i -lt 260; $i++) {
  [UI3]::ScanKey(0x08, $true, $false)
  [UI3]::ScanKey(0x08, $false, $false)
  Start-Sleep -Milliseconds 25
}
L 'backspaced260'
Start-Sleep -Milliseconds 600
L ("typed=" + [UI3]::TypeScanUni('duyvkhqpnz'))
Start-Sleep -Milliseconds 1000

Add-Type -AssemblyName System.Drawing
$b = New-Object System.Drawing.Bitmap 1920, 1080
$g = [System.Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\shot31.png')
$g.Dispose(); $b.Dispose()

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\bs3.txt' -Encoding UTF8
