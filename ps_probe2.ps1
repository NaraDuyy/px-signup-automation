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
$out = 'C:\px-signup\probe2.txt'
$lines = @()
try {
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 600
    [UI]::Click(720, 310, 90)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\p0.png'
    $ys = @(240, 290, 340, 390, 440, 490)
    $d = 1
    foreach ($y in $ys) {
        [UI]::Click(900, $y, 80)
        Start-Sleep -Milliseconds 350
        [UI]::UniChar(([string]$d)[0])
        Start-Sleep -Milliseconds 300
        $lines += ("click_y=" + $y + " typed=" + $d)
        $d++
    }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\p1.png'
    $lines += "probe_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
