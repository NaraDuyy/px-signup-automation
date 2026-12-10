$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

$user = 'duyvkhqpnz'
$pass = 'Kf7#mQz2Lp9w'

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

# Username: focus, select-all, replace
[UI3]::ClickVD(674, 320, 100)
Start-Sleep -Milliseconds 700
[UI3]::KeyCtrl(0x41)
Start-Sleep -Milliseconds 300
L ("user_typed=" + [UI3]::TypeScanUni($user))
Start-Sleep -Milliseconds 600

# Password
[UI3]::ClickVD(674, 392, 100)
Start-Sleep -Milliseconds 700
L ("pass_typed=" + [UI3]::TypeScanUni($pass))
Start-Sleep -Milliseconds 900

Add-Type -AssemblyName System.Drawing
$b = New-Object System.Drawing.Bitmap 1920, 1080
$g = [System.Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\shot26.png')
$g.Dispose(); $b.Dispose()

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\fill.txt' -Encoding UTF8
