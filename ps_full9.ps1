$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\full9.txt'
function W([string]$m) { Add-Content -Path $LOG -Value $m -Encoding ascii }
function Shot([string]$p) {
  [UI3]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($p); $g.Dispose(); $b.Dispose()
}
Remove-Item $LOG -Force
$rand = -join ((97..122) | Get-Random -Count 6 | ForEach-Object { [char]$_ })
$user = 'Duy' + $rand
$pw = 'Ply' + (-join ((65..90) + (97..122) + (48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ })) + 'k!9'
Set-Content -Path 'C:\px-signup\pending.txt' -Value ("user=$user`npw=$pw") -Encoding ascii
W "user=$user pw_len=$($pw.Length)"
try {
    W ("dpi=" + [UI3]::DpiAware())
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*run_cdp_live*' -or $_.CommandLine -like '*webview2_host*' -or $_.CommandLine -like '*stealth_driver*' -or $_.CommandLine -like '*vg_srv*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; W ("killed=" + $_.ProcessId) }
    Get-Process Volt, RobloxPlayerBeta, RobloxCrashHandler -ErrorAction SilentlyContinue | Stop-Process -Force
    Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 6
    $dat = "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat"
    if (Test-Path $dat) { Move-Item $dat ($dat + '.bak_' + (Get-Date -Format 'HHmmss')) -Force; W "dat_moved" }
    Start-Process 'roblox-player:1+launchmode:signup'
    for ($i = 0; $i -lt 45; $i++) {
        if ([UI3]::FindWindowByClass('WINDOWSCLIENT') -ne [IntPtr]::Zero) { break }
        Start-Sleep -Seconds 1
    }
    W "waited=$i"
    Start-Sleep -Seconds 9
    W ("fg=" + [UI3]::Activate('WINDOWSCLIENT'))
    [UI3]::Maximize('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 1600
    [UI3]::ClickVD(960, 470, 90)
    Start-Sleep -Seconds 3
    W "form"
    [UI3]::ClickVD(960, 215, 90)
    Start-Sleep -Milliseconds 1600
    Shot 'C:\px-signup\U1.png'
    [UI3]::ClickVD(960, 606, 90)
    Start-Sleep -Milliseconds 1800
    Shot 'C:\px-signup\U2.png'
    [UI3]::ClickVD(330, 900, 80)
    Start-Sleep -Milliseconds 900
    [UI3]::ClickVD(1150, 297, 90)
    Start-Sleep -Milliseconds 800
    W ("user_chars=" + [UI3]::TypeScan($user))
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\U3.png'
    [UI3]::ClickVD(1150, 383, 90)
    Start-Sleep -Milliseconds 800
    W ("pw_chars=" + [UI3]::TypeScan($pw))
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\U4.png'
    [UI3]::ClickVD(960, 558, 90)
    Start-Sleep -Seconds 16
    Shot 'C:\px-signup\U5.png'
    W "submitted"
} catch {
    W ("ERR=" + $_.Exception.Message)
}
W "end"
