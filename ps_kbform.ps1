$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\kbform.txt'
$lines = @()
try {
    Get-Process RobloxPlayerBeta, RobloxCrashHandler -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 3
    $dat = "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat"
    if (Test-Path $dat) { Move-Item $dat ($dat + '.bak_' + (Get-Date -Format 'HHmmss')) -Force }
    $lines += "jar_cleared=" + (-not (Test-Path $dat))
    Start-Process 'roblox-player:1+launchmode:signup'
    Start-Sleep -Seconds 25
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\kf0.png'
    [UI]::Click(960, 466, 90)
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\kf1.png'
    $lines += "clicked_create"
    [UI]::Click(952, 215, 90)
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\kf2.png'
    foreach ($ch in '04/02/2009'.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 80 }
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\kf3.png'
    $lines += "typed_date"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
