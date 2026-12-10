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
function Pd([string]$dir, [int]$n, [double]$gap) { Pad-Send ('{"dpad":"' + $dir + '","n":' + $n + ',"gap":' + $gap + '}') }
$out = 'C:\px-signup\cyc10.txt'
$lines = @()
try {
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 600
    $lines += (Pd 'UP' 1 0.3); Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\m0.png'
    $lines += (Pd 'DOWN' 7 0.3); Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\m1.png'
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
