$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\p3b.txt'
function W([string]$m) { Add-Content -Path $LOG -Value $m -Encoding ascii }
function Shot([string]$p) {
  [UI3]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($p); $g.Dispose(); $b.Dispose()
}
Remove-Item $LOG -Force
W ("fg=" + [UI3]::Activate('WINDOWSCLIENT'))
Start-Sleep -Milliseconds 800
[UI3]::ClickVD(800, 297, 90)
Start-Sleep -Milliseconds 700
W ("scan_xy=" + [UI3]::TypeScan('xy'))
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\W4.png'
[UI3]::Key(0x41)
Start-Sleep -Milliseconds 250
[UI3]::Key(0x42)
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\W5.png'
[UI3]::ClickVD(1150, 297, 90)
Start-Sleep -Milliseconds 700
W ("scan_zz=" + [UI3]::TypeScan('zz'))
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\W6.png'
W "end"
