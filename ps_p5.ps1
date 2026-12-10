$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\p5.txt'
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
Set-Clipboard -Value 'Cl1pTest!23'
W ("clip=" + (Get-Clipboard))
W ("fg=" + [UI3]::Activate('WINDOWSCLIENT'))
Start-Sleep -Milliseconds 900
[UI3]::ClickVD(1100, 411, 90) | Out-Null
Start-Sleep -Milliseconds 1400
[UI3]::KeyCtrl(0x56)
Start-Sleep -Milliseconds 1200
Shot 'C:\px-signup\Z1.png'
W "pasted"
Start-Sleep -Milliseconds 1500
W ("typed=" + [UI3]::TypeScan('timing'))
Start-Sleep -Milliseconds 1000
Shot 'C:\px-signup\Z2.png'
W "end"
