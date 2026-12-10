$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\probe1.txt'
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
[UI3]::Key(0x09)
Start-Sleep -Milliseconds 800
Shot 'C:\px-signup\W1.png'
W ("abc=" + [UI3]::TypeScan('abc'))
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\W2.png'
[UI3]::Key(0x09)
Start-Sleep -Milliseconds 600
W ("def=" + [UI3]::TypeScan('def'))
Start-Sleep -Milliseconds 900
Shot 'C:\px-signup\W3.png'
W "end"
