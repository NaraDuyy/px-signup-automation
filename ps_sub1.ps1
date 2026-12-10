$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd.ps1
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\sub1.txt'
$lines = @()
try {
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 600
    $lines += (Pad DOWN DOWN DOWN wait0.8)
    Shot 'C:\px-signup\sb0.png'
    $lines += (Pad A wait1.2)
    Start-Sleep -Seconds 6
    Shot 'C:\px-signup\sb1.png'
    Start-Sleep -Seconds 8
    Shot 'C:\px-signup\sb2.png'
    $lines += "submitted"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
