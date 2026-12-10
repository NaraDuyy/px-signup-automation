$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\probe4.txt'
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
Start-Sleep -Milliseconds 900
[UI3]::ClickVD(800, 411, 90) | Out-Null
Start-Sleep -Milliseconds 800
W ("q=" + [UI3]::TypeScan('q'))
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\Y1.png'
[UI3]::ClickVD(1000, 455, 90) | Out-Null
Start-Sleep -Milliseconds 800
W ("w=" + [UI3]::TypeScan('w'))
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\Y2.png'
[UI3]::ClickVD(1100, 411, 90) | Out-Null
Start-Sleep -Milliseconds 800
W ("e=" + [UI3]::TypeScan('e'))
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\Y3.png'
W "end"
