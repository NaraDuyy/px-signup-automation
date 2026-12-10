$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  [UI3]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\scan6.txt'
$lines = @()
try {
    $lines += "dpi=" + [UI3]::DpiAware()
    Get-Process cmd, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI3]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 900
    [UI3]::ClickVD(960, 606, 90)
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\F0.png'
    [UI3]::ClickVD(900, 290, 90)
    Start-Sleep -Milliseconds 700
    $lines += "scan=" + [UI3]::TypeScan('PadType2')
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\F1.png'
    $lines += "typed_pad_alive"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
