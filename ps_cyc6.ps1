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
$out = 'C:\px-signup\cyc6.txt'
$lines = @()
try {
    Get-Process msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    if (-not (Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' })) {
        Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
        Start-Sleep -Seconds 4
    }
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 700
    [UI]::Click(960, 434, 90)
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\g0.png'
    [UI]::Click(780, 215, 90)
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\g1.png'
    $lines += "month_clicked"
    [UI]::Click(780, 215, 90)
    Start-Sleep -Milliseconds 600
    [UI]::Click(1080, 215, 90)
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\g2.png'
    $lines += "day_attempted"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
