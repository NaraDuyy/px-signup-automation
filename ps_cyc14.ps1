$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  [UI]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\cyc14.txt'
$lines = @()
try {
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 700
    [UI]::Click(718, 310, 90)
    Start-Sleep -Milliseconds 600
    [UI]::Click(718, 310, 90)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\s0.png'
    [UI]::Key(0x09)
    Start-Sleep -Milliseconds 500
    [UI]::UniChar('X')
    Start-Sleep -Milliseconds 400
    Shot 'C:\px-signup\s1.png'
    $lines += "closed_and_probed"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
