$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -Path 'C:\px-signup\wheel.dll'

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

if ($fg) {
  [UI3]::ClickVD(1200, 434, 90)
  Start-Sleep -Milliseconds 600
  [WHL]::Wheel(1200, 434, 30)
  L 'wheeled -30 on year column'
  Start-Sleep -Milliseconds 1500

  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save('C:\px-signup\shot17.png')
  $g.Dispose(); $b.Dispose()
}

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\bday2.txt' -Encoding UTF8
