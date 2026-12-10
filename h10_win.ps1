$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -Path 'C:\px-signup\wctl.dll'

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)

$h = [UI3]::FindWindowByClass('WINDOWSCLIENT')
L ("hwnd=" + $h)
if ($h -ne [IntPtr]::Zero) {
  L ([WCTL]::RestoreSize($h, 40, 30, 1280, 860))
  Start-Sleep -Milliseconds 1200
  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save('C:\px-signup\shot19.png')
  $g.Dispose(); $b.Dispose()
}

$out -join "`r`n" | Set-Content -Path 'C:\px-signup\win.txt' -Encoding UTF8
