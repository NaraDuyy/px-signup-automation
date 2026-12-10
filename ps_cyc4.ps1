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
$out = 'C:\px-signup\cyc4.txt'
$lines = @()
try {
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 600
    for ($i = 0; $i -lt 9; $i++) { $lines += (Pad DOWN); Start-Sleep -Milliseconds 260 }
    $lines += (Pad A)
    Start-Sleep -Milliseconds 1000
    Shot 'C:\px-signup\d1.png'
    $lines += "year_committed"
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Sleep -Seconds 3
    $lines += "fg2=" + [UI]::Activate('WINDOWSCLIENT')
    Shot 'C:\px-signup\d2.png'
    for ($i = 0; $i -lt 4; $i++) { [UI]::Key(0x09); Start-Sleep -Milliseconds 380 }
    foreach ($ch in 'Zq'.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 100 }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\d3.png'
    $lines += "typed_probe"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
