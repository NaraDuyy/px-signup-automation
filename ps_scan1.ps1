$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd2.ps1
function Shot([string]$path) {
  [UI3]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\scan1.txt'
$lines = @()
try {
    $lines += "dpi=" + [UI3]::DpiAware()
    if (-not (Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' })) {
        Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
        Start-Sleep -Seconds 5
    }
    Get-Process RobloxPlayerBeta, RobloxCrashHandler -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 4
    $dat = "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat"
    if (Test-Path $dat) { Move-Item $dat ($dat + '.bak_' + (Get-Date -Format 'HHmmss')) -Force }
    Start-Process 'roblox-player:1+launchmode:signup'
    Start-Sleep -Seconds 33
    Get-Process cmd, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI3]::Activate('WINDOWSCLIENT')
    [UI3]::Maximize('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 1500
    $h = [UI3]::FindWindowByClass('WINDOWSCLIENT')
    $lines += ([UI3]::Focus($h))
    [UI3]::ClickVD(960, 470, 90)
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\L0.png'
    $lines += "landing_clicked"
    [UI3]::ClickVD(900, 290, 90)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\U0.png'
    $lines += ([UI3]::Focus($h))
    $n1 = [UI3]::TypeScan('Scan123')
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\S1.png'
    $lines += "scan_keys=$n1"
    foreach ($ch in 'Uni456'.ToCharArray()) { [UI3]::TypeScanUni([string]$ch) | Out-Null; Start-Sleep -Milliseconds 60 }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\S2.png'
    $lines += "after_uni"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
