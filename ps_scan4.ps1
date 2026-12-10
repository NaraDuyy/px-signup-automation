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
$out = 'C:\px-signup\scan4.txt'
$lines = @()
try {
    $lines += "dpi=" + [UI3]::DpiAware()
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Get-Process RobloxPlayerBeta, RobloxCrashHandler -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 4
    $dat = "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat"
    if (Test-Path $dat) { Move-Item $dat ($dat + '.bak_' + (Get-Date -Format 'HHmmss')) -Force }
    Start-Process 'roblox-player:1+launchmode:signup'
    Start-Sleep -Seconds 33
    Get-Process cmd, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI3]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    [UI3]::ClickVD(960, 470, 90)
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\D0.png'
    [UI3]::ClickVD(900, 216, 90)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\D1.png'
    $null = [UI3]::TypeScan('04022009')
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\D2.png'
    $lines += "typed_date"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
