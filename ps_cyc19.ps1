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
$out = 'C:\px-signup\cyc19.txt'
$lines = @()
$pending = Get-Content 'C:\px-signup\pending.txt'
$user = ($pending | Where-Object { $_ -like 'user=*' }) -replace '^user=', ''
$pw = ($pending | Where-Object { $_ -like 'pw=*' }) -replace '^pw=', ''
$lines += "user=$user"
try {
    if (-not (Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' })) {
        Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\vg_srv.py' -WindowStyle Hidden
        Start-Sleep -Seconds 5
    }
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    [UI]::Click(900, 219, 90)
    Start-Sleep -Seconds 1
    $lines += (Pad A)
    Start-Sleep -Seconds 2
    Shot 'C:\px-signup\x0.png'
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Sleep -Seconds 3
    $lines += "pad_dropped fg2=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 700
    [UI]::Click(900, 290, 90)
    Start-Sleep -Milliseconds 700
    foreach ($ch in $user.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\x1.png'
    [UI]::Click(900, 362, 90)
    Start-Sleep -Milliseconds 700
    foreach ($ch in $pw.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 70 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\x2.png'
    $lines += "typed"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
