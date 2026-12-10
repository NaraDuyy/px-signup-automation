$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Windows.Forms

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

[UI3]::ClickVD(674, 320, 100)
Start-Sleep -Milliseconds 700
[System.Windows.Forms.SendKeys]::SendWait('{BS 70}')
Start-Sleep -Milliseconds 500
L ("typed=" + [UI3]::TypeScanUni('duyvkhqpnz'))
Start-Sleep -Milliseconds 1000

Add-Type -AssemblyName System.Drawing
$b = New-Object System.Drawing.Bitmap 1920, 1080
$g = [System.Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\shot27.png')
$g.Dispose(); $b.Dispose()

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\clear.txt' -Encoding UTF8
