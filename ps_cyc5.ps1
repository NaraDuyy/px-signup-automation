$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd2.ps1
function Shot([string]$path) {
  [UI]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\cyc5.txt'
$lines = @()
$rand = -join ((97..122) | Get-Random -Count 6 | ForEach-Object { [char]$_ })
$user = 'Duy' + $rand
$pw = 'Ply' + (-join ((65..90) + (97..122) + (48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ })) + 'k!9'
$lines += "user=$user"
Set-Content -Path 'C:\px-signup\pending.txt' -Value ("user=$user`npw=$pw") -Encoding ascii
try {
    if (-not (Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' })) {
        Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
        Start-Sleep -Seconds 4
    }
    Get-Process RobloxPlayerBeta, RobloxCrashHandler -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 3
    $dat = "$env:LOCALAPPDATA\Roblox\LocalStorage\RobloxCookies.dat"
    if (Test-Path $dat) { Move-Item $dat ($dat + '.bak_' + (Get-Date -Format 'HHmmss')) -Force }
    Start-Process 'roblox-player:1+launchmode:signup'
    Start-Sleep -Seconds 30
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    $lines += (Pad A); Start-Sleep -Milliseconds 1500
    Shot 'C:\px-signup\f0.png'
    $lines += (Pad A); Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\f1.png'
    $lines += (Pad DOWN); Start-Sleep -Milliseconds 300
    $lines += (Pad DOWN); Start-Sleep -Milliseconds 300
    $lines += (Pad A); Start-Sleep -Milliseconds 1000
    Shot 'C:\px-signup\f2.png'
    $lines += (Pad RIGHT); Start-Sleep -Milliseconds 400
    $lines += (Pad A); Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\f3.png'
    $lines += (Pad DOWN); Start-Sleep -Milliseconds 300
    $lines += (Pad A); Start-Sleep -Milliseconds 1000
    $lines += (Pad RIGHT); Start-Sleep -Milliseconds 400
    $lines += (Pad A); Start-Sleep -Milliseconds 1400
    Shot 'C:\px-signup\f4.png'
    $lines += "year_list_open"
    [UI]::Click(1080, 726, 90)
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\f5.png'
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Sleep -Seconds 3
    $lines += "pad_dropped fg2=" + [UI]::Activate('WINDOWSCLIENT')
    Shot 'C:\px-signup\f6.png'
    [UI]::Click(900, 340, 90)
    Start-Sleep -Milliseconds 600
    foreach ($ch in $user.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 400
    [UI]::Key(0x09)
    Start-Sleep -Milliseconds 500
    foreach ($ch in $pw.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\f7.png'
    $lines += "typed"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
