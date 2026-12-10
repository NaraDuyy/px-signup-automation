$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Windows.Forms

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

if ($fg) {
  [UI3]::ClickVD(1200, 434, 90)
  Start-Sleep -Milliseconds 800
  [System.Windows.Forms.SendKeys]::SendWait('{UP 25}')
  L 'sent UP x25 on year column'
  Start-Sleep -Milliseconds 1200

  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save('C:\px-signup\shot16.png')
  $g.Dispose(); $b.Dispose()
}

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\bday.txt' -Encoding UTF8
