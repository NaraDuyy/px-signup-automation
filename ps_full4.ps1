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
$out = 'C:\px-signup\full4.txt'
$lines = @()
$rand = -join ((97..122) | Get-Random -Count 6 | ForEach-Object { [char]$_ })
$user = 'Duy' + $rand
$pw = 'Ply' + (-join ((65..90) + (97..122) + (48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ })) + 'k!9'
Set-Content -Path 'C:\px-signup\pending.txt' -Value ("user=$user`npw=$pw") -Encoding ascii
$lines += "user=$user"
try {
    $lines += "dpi=" + [UI3]::DpiAware()
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Get-Process RobloxPlayerBeta, RobloxCrashHandler -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 5
    $dat = "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat"
    if (Test-Path $dat) { Move-Item $dat ($dat + '.bak_' + (Get-Date -Format 'HHmmss')) -Force }
    Start-Process 'roblox-player:1+launchmode:signup'
    for ($i = 0; $i -lt 45; $i++) {
        if ([UI3]::FindWindowByClass('WINDOWSCLIENT') -ne [IntPtr]::Zero) { break }
        Start-Sleep -Seconds 1
    }
    Start-Sleep -Seconds 8
    $lines += "waited=$i"
    Get-Process cmd, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI3]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 900
    [UI3]::ClickVD(960, 470, 90)
    Start-Sleep -Seconds 3
    [UI3]::ClickVD(900, 290, 90)
    Start-Sleep -Milliseconds 600
    $lines += "user_chars=" + [UI3]::TypeScan($user)
    Start-Sleep -Milliseconds 400
    [UI3]::Key(0x09)
    Start-Sleep -Milliseconds 500
    $lines += "pw_chars=" + [UI3]::TypeScan($pw)
    Start-Sleep -Milliseconds 700
    Shot 'C:\px-signup\K1.png'
    Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
    Start-Sleep -Seconds 7
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg2=" + [UI3]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\K2.png'
    [UI3]::ClickVD(900, 250, 90)
    Start-Sleep -Milliseconds 1400
    Shot 'C:\px-signup\K3.png'
    [UI3]::ClickVD(960, 606, 90)
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\K4.png'
    [UI3]::ClickVD(900, 558, 90)
    Start-Sleep -Seconds 15
    Shot 'C:\px-signup\K5.png'
    $lines += "submitted"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
