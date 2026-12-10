$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
$LOG = 'C:\px-signup\full11.txt'
function W([string]$m) { Add-Content -Path $LOG -Value $m -Encoding ascii }
function Shot([string]$p) {
  [UI3]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($p); $g.Dispose(); $b.Dispose()
}
function EF([string]$tag) {
  $ok = [UI3]::Activate('WINDOWSCLIENT')
  W ("ef[$tag]=$ok")
  Start-Sleep -Milliseconds 350
}
function Focus2([int]$x, [int]$y) {
  [UI3]::ClickVD($x, $y, 90) | Out-Null
  Start-Sleep -Milliseconds 300
  [UI3]::ClickVD($x, $y, 90) | Out-Null
  Start-Sleep -Milliseconds 500
}
function Pre() {
  [UI3]::Key(0x58) | Out-Null
  Start-Sleep -Milliseconds 220
  [UI3]::Key(0x08) | Out-Null
  Start-Sleep -Milliseconds 260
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
    Get-Process msedgewebview2, msedge, cmd -ErrorAction SilentlyContinue | Stop-Process -Force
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
    EF 'start'
    [UI3]::Maximize('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 1600
    EF 'land'
    [UI3]::ClickVD(960, 470, 90) | Out-Null
    Start-Sleep -Milliseconds 900
    [UI3]::ClickVD(960, 470, 90) | Out-Null
    Start-Sleep -Seconds 3
    W "form"
    Shot 'C:\px-signup\S0.png'
    EF 'bd'
    [UI3]::ClickVD(960, 215, 90) | Out-Null
    Start-Sleep -Milliseconds 1600
    [UI3]::ClickVD(960, 606, 90) | Out-Null
    Start-Sleep -Milliseconds 1800
    [UI3]::ClickVD(330, 900, 80) | Out-Null
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\S1.png'
    EF 'user'
    Focus2 1150 297
    Pre
    W ("user_chars=" + [UI3]::TypeScan($user))
    Start-Sleep -Milliseconds 800
    Shot 'C:\px-signup\S2.png'
    EF 'pw'
    Focus2 1150 383
    Pre
    W ("pw_chars=" + [UI3]::TypeScan($pw))
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\S3.png'
    EF 'submit'
    [UI3]::ClickVD(960, 558, 90) | Out-Null
    Start-Sleep -Milliseconds 600
    [UI3]::ClickVD(960, 558, 90) | Out-Null
    Start-Sleep -Seconds 16
    Shot 'C:\px-signup\S4.png'
    W "submitted"
} catch {
    W ("ERR=" + $_.Exception.Message)
}
W "end"
