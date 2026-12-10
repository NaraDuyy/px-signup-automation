$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\full7.txt'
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
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*run_cdp_live*' -or $_.CommandLine -like '*webview2_host*' -or $_.CommandLine -like '*stealth_driver*' -or $_.CommandLine -like '*vg_srv*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; W ("killed=" + $_.ProcessId) }
    Get-Process Volt, RobloxPlayerBeta, RobloxCrashHandler -ErrorAction SilentlyContinue | Stop-Process -Force
    Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 6
    W ("xna=" + ((Get-PnpDevice -Class XnaComposite -ErrorAction SilentlyContinue | Select-Object -First 1).Status))
    $dat = "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat"
    if (Test-Path $dat) { Move-Item $dat ($dat + '.bak_' + (Get-Date -Format 'HHmmss')) -Force; W "dat_moved" }
    Start-Process 'roblox-player:1+launchmode:signup'
    for ($i = 0; $i -lt 45; $i++) {
        if ([UI3]::FindWindowByClass('WINDOWSCLIENT') -ne [IntPtr]::Zero) { break }
        Start-Sleep -Seconds 1
    }
    W "waited=$i"
    Start-Sleep -Seconds 9
    $fg = [UI3]::Activate('WINDOWSCLIENT')
    W "fg=$fg"
    if (-not $fg) { Shot 'C:\px-signup\X0.png'; W "ABORT_nofg" }
    else {
        [UI3]::Maximize('WINDOWSCLIENT')
        Start-Sleep -Milliseconds 1600
        $r = [UI3]::RectOf('WINDOWSCLIENT')
        W ("rect=" + $r.l + "," + $r.t + "," + $r.r + "," + $r.b)
        Shot 'C:\px-signup\Q0.png'
        [UI3]::ClickVD(960, 470, 90)
        Start-Sleep -Seconds 3
        Shot 'C:\px-signup\Q1.png'
        W "form"
        Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
        Start-Sleep -Seconds 8
        W ("fg2=" + [UI3]::Activate('WINDOWSCLIENT'))
        Start-Sleep -Milliseconds 1200
        Shot 'C:\px-signup\Q2.png'
        [UI3]::ClickVD(960, 215, 90)
        Start-Sleep -Milliseconds 1500
        Shot 'C:\px-signup\Q3.png'
        [UI3]::ClickVD(960, 606, 90)
        Start-Sleep -Seconds 2
        Shot 'C:\px-signup\Q4.png'
        W "birthday"
        Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; W ("killed_srv=" + $_.ProcessId) }
        Start-Sleep -Seconds 6
        W ("fg3=" + [UI3]::Activate('WINDOWSCLIENT'))
        Start-Sleep -Milliseconds 1200
        Shot 'C:\px-signup\Q5.png'
        [UI3]::ClickVD(960, 291, 90)
        Start-Sleep -Milliseconds 700
        W ("user_chars=" + [UI3]::TypeScan($user))
        Start-Sleep -Milliseconds 400
        [UI3]::Key(0x09)
        Start-Sleep -Milliseconds 600
        W ("pw_chars=" + [UI3]::TypeScan($pw))
        Start-Sleep -Milliseconds 800
        Shot 'C:\px-signup\Q6.png'
        [UI3]::ClickVD(960, 558, 90)
        Start-Sleep -Seconds 15
        Shot 'C:\px-signup\Q7.png'
        W "submitted"
    }
} catch {
    W ("ERR=" + $_.Exception.Message)
}
W "end"
