param(
  [string]$Log = 'C:\px-signup\flow.txt',
  [string]$Shot = ''
)

$ErrorActionPreference = 'Continue'
Add-Type -Path 'C:\px-signup\ui3.dll'

$out = New-Object System.Collections.ArrayList
function L([string]$m) { [void]$out.Add($m) }

[void][UI3]::DpiAware()
$fg = [UI3]::Activate('WINDOWSCLIENT')
L ("fg=" + $fg)
if (-not $fg) { $out -join "`r`n" | Set-Content $Log; exit }

# Birthday date field
[UI3]::ClickVD(960, 218, 90)
Start-Sleep -Milliseconds 700
L ("typed_date=" + [UI3]::TypeScan('01011995'))
Start-Sleep -Milliseconds 500

if ($Shot -ne '') {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type -AssemblyName System.Drawing
  $b = New-Object System.Drawing.Bitmap 1920, 1080
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($Shot)
  $g.Dispose(); $b.Dispose()
}

$out -join "`r`n" | Set-Content -Path $Log -Encoding UTF8
