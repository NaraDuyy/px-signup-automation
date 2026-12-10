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
$out = 'C:\px-signup\cyc1.txt'
$lines = @()
try {
    $srv = Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' }
    if (-not $srv) {
        Start-Process -FilePath 'python' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
        Start-Sleep -Seconds 4
    }
    $lines += "pad_srv=" + ((Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' }) | Measure-Object).Count
    Get-Process RobloxPlayerBeta, RobloxCrashHandler -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 3
    $dat = "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat"
    if (Test-Path $dat) { Move-Item $dat ($dat + '.bak_' + (Get-Date -Format 'HHmmss')) -Force }
    Start-Process 'roblox-player:1+launchmode:signup'
    Start-Sleep -Seconds 28
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\c0.png'
    $lines += (Pad A wait2)
    Shot 'C:\px-signup\c1.png'
    $lines += "form_ref"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
