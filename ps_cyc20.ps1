$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
function Shot([string]$path) {
  [UI]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
$out = 'C:\px-signup\cyc20.txt'
$lines = @()
$pending = Get-Content 'C:\px-signup\pending.txt'
$user = ($pending | Where-Object { $_ -like 'user=*' }) -replace '^user=', ''
$pw = ($pending | Where-Object { $_ -like 'pw=*' }) -replace '^pw=', ''
$lines += "user=$user"
try {
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Sleep -Seconds 12
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 800
    [UI]::Click(900, 290, 90)
    Start-Sleep -Milliseconds 800
    [UI]::CtrlA()
    Start-Sleep -Milliseconds 200
    foreach ($ch in $user.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 80 }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\y1.png'
    [UI]::Click(900, 362, 90)
    Start-Sleep -Milliseconds 800
    foreach ($ch in $pw.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 80 }
    Start-Sleep -Milliseconds 600
    Shot 'C:\px-signup\y2.png'
    $lines += "typed"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
