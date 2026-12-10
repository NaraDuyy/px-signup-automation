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
$out = 'C:\px-signup\cyc18.txt'
$lines = @()
try {
    Get-Process cmd, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    [UI]::Click(960, 470, 90)
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\w0.png'
    [UI]::Click(960, 470, 90)
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\w1.png'
    $lines += "clicked_twice"
    $ys = @(380, 420, 460)
    $d = 1
    foreach ($y in $ys) {
        [UI]::Click(900, $y, 80)
        Start-Sleep -Milliseconds 400
        [UI]::UniChar(([string]$d)[0])
        Start-Sleep -Milliseconds 300
        $d++
    }
    Shot 'C:\px-signup\w2.png'
    $lines += "grid_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
