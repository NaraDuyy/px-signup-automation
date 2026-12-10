$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Windows.Forms

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

# triple-click to select the whole value, then replace it
[UI3]::ClickVD(674, 320, 60)
Start-Sleep -Milliseconds 120
[UI3]::ClickVD(674, 320, 60)
Start-Sleep -Milliseconds 120
[UI3]::ClickVD(674, 320, 60)
Start-Sleep -Milliseconds 600
[System.Windows.Forms.SendKeys]::SendWait('^a')
Start-Sleep -Milliseconds 300
[System.Windows.Forms.SendKeys]::SendWait('{DEL}')
Start-Sleep -Milliseconds 400
L ("typed=" + [UI3]::TypeScanUni('duyvkhqpnz'))
Start-Sleep -Milliseconds 1000

Add-Type -AssemblyName System.Drawing
$b = New-Object System.Drawing.Bitmap 1920, 1080
$g = [System.Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\shot28.png')
$g.Dispose(); $b.Dispose()

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\tri.txt' -Encoding UTF8
