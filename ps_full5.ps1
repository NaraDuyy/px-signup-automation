$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\full5.txt'
function W([string]$m) { Add-Content -Path $LOG -Value $m -Encoding ascii }
function Shot([string]$path) {
  [UI3]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
Remove-Item $LOG -Force
$rand = -join ((97..122) | Get-Random -Count 6 | ForEach-Object { [char]$_ })
$user = 'Duy' + $rand
$pw = 'Ply' + (-join ((65..90) + (97..122) + (48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ })) + 'k!9'
Set-Content -Path 'C:\px-signup\pending.txt' -Value ("user=$user`npw=$pw") -Encoding ascii
W "user=$user"
try {
    W ("dpi=" + [UI3]::DpiAware())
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
    Start-Sleep -Milliseconds 2000
    $r = [UI3]::RectOf('WINDOWSCLIENT')
    W ("rect=" + $r.l + "," + $r.t + "," + $r.r + "," + $r.b)
    $cx = [int](($r.l + $r.r) / 2)
    Shot 'C:\px-signup\R0.png'
    $yLand = $r.t + 478
    $yUser = $r.t + 299
    $yPw = $r.t + 433
    $yBtn = $r.t + 618
    $yBd = $r.t + 223
    W "y: land=$yLand user=$yUser pw=$yPw btn=$yBtn bd=$yBd cx=$cx"
    [UI3]::ClickVD($cx, $yLand, 90)
    Start-Sleep -Seconds 3
    Shot 'C:\px-signup\R1.png'
    [UI3]::ClickVD($cx, $yUser, 90)
    Start-Sleep -Milliseconds 700
    W ("user_chars=" + [UI3]::TypeScan($user))
    Start-Sleep -Milliseconds 400
    [UI3]::Key(0x09)
    Start-Sleep -Milliseconds 500
    W ("pw_chars=" + [UI3]::TypeScan($pw))
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\R2.png'
    Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
    Start-Sleep -Seconds 7
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    W ("fg2=" + [UI3]::Activate('WINDOWSCLIENT'))
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\R3.png'
    W "pad_on_shot"
} catch {
    W ("ERR=" + $_.Exception.Message)
}
W "end"
