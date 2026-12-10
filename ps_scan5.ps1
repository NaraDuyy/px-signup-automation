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
$out = 'C:\px-signup\scan5.txt'
$lines = @()
try {
    $lines += "dpi=" + [UI3]::DpiAware()
    if (-not (Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' })) {
        Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
        Start-Sleep -Seconds 6
    }
    Get-Process cmd, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI3]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 1200
    [UI3]::ClickVD(900, 290, 90)
    Start-Sleep -Milliseconds 600
    $lines += "scan=" + [UI3]::TypeScan('PadType1')
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\E1.png'
    $lines += "form_variant_check"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
