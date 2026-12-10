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
$out = 'C:\px-signup\scan2.txt'
$lines = @()
try {
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Sleep -Seconds 4
    Get-Process cmd, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI3]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    [UI3]::ClickVD(900, 290, 90)
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\T0.png'
    $n1 = [UI3]::TypeScan('Scan123')
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\T1.png'
    $lines += "scan=$n1"
    foreach ($ch in 'Uni456'.ToCharArray()) { [UI3]::TypeScanUni([string]$ch) | Out-Null; Start-Sleep -Milliseconds 60 }
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\T2.png'
    $lines += "uni_done"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
