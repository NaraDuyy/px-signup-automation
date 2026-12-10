$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')

Add-Type -AssemblyName System.Drawing
$b = New-Object System.Drawing.Bitmap 1920, 1080
$g = [System.Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\shot40.png')
$g.Dispose(); $b.Dispose()

("fg=" + $fg) | Set-Content -Path 'C:\px-signup\shot40.txt' -Encoding UTF8
