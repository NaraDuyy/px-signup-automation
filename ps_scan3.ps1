$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui3.dll'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd2.ps1
function Shot([string]$path) {
  [UI3]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\scan3.txt'
$lines = @()
$rand = -join ((97..122) | Get-Random -Count 6 | ForEach-Object { [char]$_ })
$user = 'Duy' + $rand
$pw = 'Ply' + (-join ((65..90) + (97..122) + (48..57) | Get-Random -Count 8 | ForEach-Object { [char]$_ })) + 'k!9'
Set-Content -Path 'C:\px-signup\pending.txt' -Value ("user=$user`npw=$pw") -Encoding ascii
$lines += "user=$user"
try {
    $lines += "dpi=" + [UI3]::DpiAware()
    if (-not (Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' })) {
        Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
        Start-Sleep -Seconds 5
    }
    Get-Process cmd, msedge -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI3]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    [UI3]::ClickVD(900, 216, 90)
    Start-Sleep -Milliseconds 1200
    $lines += (Pad A)
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\B0.png'
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Sleep -Seconds 4
    $lines += "fg2=" + [UI3]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    [UI3]::ClickVD(900, 290, 90)
    Start-Sleep -Milliseconds 500
    $lines += "scan_user=" + [UI3]::TypeScan($user)
    Start-Sleep -Milliseconds 500
    [UI3]::ClickVD(900, 380, 90)
    Start-Sleep -Milliseconds 500
    $lines += "scan_pw=" + [UI3]::TypeScan($pw)
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\B1.png'
    [UI3]::ClickVD(900, 558, 90)
    Start-Sleep -Seconds 12
    Shot 'C:\px-signup\B2.png'
    $lines += "submitted"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
