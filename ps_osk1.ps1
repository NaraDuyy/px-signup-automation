$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd2.ps1
function Shot([string]$path) {
  [UI]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\osk1.txt'
$lines = @()
try {
    Get-Process msedge, cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    $lines += (Pad DOWN)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\o0.png'
    $lines += (Pad A)
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\o1.png'
    $lines += "a_pressed"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
