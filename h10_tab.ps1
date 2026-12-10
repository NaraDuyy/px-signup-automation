$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Windows.Forms

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

if ($fg) {
  [System.Windows.Forms.SendKeys]::SendWait('+{TAB}')
  Start-Sleep -Milliseconds 500
  [System.Windows.Forms.SendKeys]::SendWait('+{TAB}')
  Start-Sleep -Milliseconds 700
  L ("typed=" + [UI3]::TypeScan('duyvkhqpnz'))
  Start-Sleep -Milliseconds 800

  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save('C:\px-signup\shot23.png')
  $g.Dispose(); $b.Dispose()
}

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\tab.txt' -Encoding UTF8
