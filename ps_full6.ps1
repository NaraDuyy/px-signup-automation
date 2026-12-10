$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\full6.txt'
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
W "user=$user"
try {
    W ("dpi=" + [UI3]::DpiAware())
    Get-Process Volt -ErrorAction SilentlyContinue | Stop-Process -Force
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; W ("killed_srv=" + $_.ProcessId) }
    Get-Process RobloxPlayerBeta, RobloxCrashHandler -ErrorAction SilentlyContinue | Stop-Process -Force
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
    Get-Process cmd, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    W ("fg=" + [UI3]::Activate('WINDOWSCLIENT'))
    [UI3]::Maximize('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 1800
    W ("rect=" + [UI3]::RectOf('WINDOWSCLIENT').l + "," + [UI3]::RectOf('WINDOWSCLIENT').t)
    Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
    Start-Sleep -Seconds 8
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    W ("fg2=" + [UI3]::Activate('WINDOWSCLIENT'))
    Start-Sleep -Milliseconds 1000
    [UI3]::ClickVD(960, 470, 90)
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\P0.png'
    W "form_stage"
    [UI3]::ClickVD(960, 215, 90)
    Start-Sleep -Milliseconds 1400
    Shot 'C:\px-signup\P1.png'
    [UI3]::ClickVD(960, 606, 90)
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\P2.png'
    W "birthday_stage"
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; W ("killed2=" + $_.ProcessId) }
    Start-Sleep -Seconds 6
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    W ("fg3=" + [UI3]::Activate('WINDOWSCLIENT'))
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\P3.png'
    [UI3]::ClickVD(960, 291, 90)
    Start-Sleep -Milliseconds 700
    W ("user_chars=" + [UI3]::TypeScan($user))
    Start-Sleep -Milliseconds 400
    [UI3]::Key(0x09)
    Start-Sleep -Milliseconds 600
    W ("pw_chars=" + [UI3]::TypeScan($pw))
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\P4.png'
    [UI3]::ClickVD(960, 558, 90)
    Start-Sleep -Seconds 15
    Shot 'C:\px-signup\P5.png'
    W "submitted"
} catch {
    W ("ERR=" + $_.Exception.Message)
}
W "end"
