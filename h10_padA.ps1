$ErrorActionPreference = 'Continue'
. C:\px-signup\padcmd.ps1

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

$r = Pad A
L ("tapA=" + ($r -join ','))
Start-Sleep -Milliseconds 2500

Add-Type -Path 'C:\px-signup\ui3.dll'
[void][UI3]::DpiAware()
L ("fg=" + [UI3]::Activate('WINDOWSCLIENT'))
Start-Sleep -Milliseconds 600

Add-Type -AssemblyName System.Drawing
$b = New-Object System.Drawing.Bitmap 1920, 1080
$g = [System.Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\shot43.png')
$g.Dispose(); $b.Dispose()

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\padA2.txt' -Encoding UTF8
