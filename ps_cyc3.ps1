$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
. C:\px-signup\padcmd.ps1
function Shot([string]$path) {
  [UI]::HideConsoles() | Out-Null
  Start-Sleep -Milliseconds 200
  $b = New-Object Drawing.Bitmap 1920, 1080
  $g = [Drawing.Graphics]::FromImage($b)
  $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
  $b.Save($path); $g.Dispose(); $b.Dispose()
}
function Dpad([string]$d, [int]$n) { for ($i = 0; $i -lt $n; $i++) { Pad-Send ('{"dpad":"' + $d + '","n":1}') | Out-Null; Start-Sleep -Milliseconds 220 } }
$out = 'C:\px-signup\cyc3.txt'
$lines = @()
try {
    Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
    $lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
    Start-Sleep -Milliseconds 600
    Pad-Send '{"tap":"A"}' | Out-Null
    Start-Sleep -Milliseconds 1200
    Shot 'C:\px-signup\b1.png'
    Dpad 'DOWN' 3
    Shot 'C:\px-signup\b2.png'
    Pad-Send '{"tap":"A"}' | Out-Null
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\b3.png'
    Pad-Send '{"dpad":"RIGHT","n":1}' | Out-Null
    Start-Sleep -Milliseconds 400
    Pad-Send '{"tap":"A"}' | Out-Null
    Start-Sleep -Milliseconds 1000
    Shot 'C:\px-signup\b4.png'
    Dpad 'DOWN' 2
    Pad-Send '{"tap":"A"}' | Out-Null
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\b5.png'
    Pad-Send '{"dpad":"RIGHT","n":1}' | Out-Null
    Start-Sleep -Milliseconds 400
    Pad-Send '{"tap":"A"}' | Out-Null
    Start-Sleep -Milliseconds 1000
    Shot 'C:\px-signup\b6.png'
    Dpad 'DOWN' 16
    Pad-Send '{"tap":"A"}' | Out-Null
    Start-Sleep -Milliseconds 900
    Shot 'C:\px-signup\b7.png'
    $lines += "birthday_done"
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    Start-Sleep -Seconds 3
    [UI]::Activate('WINDOWSCLIENT') | Out-Null
    Shot 'C:\px-signup\b8.png'
    for ($i = 0; $i -lt 4; $i++) { [UI]::Key(0x09); Start-Sleep -Milliseconds 350 }
    Start-Sleep -Milliseconds 400
    foreach ($ch in 'Zq'.ToCharArray()) { [UI]::UniChar($ch); Start-Sleep -Milliseconds 90 }
    Start-Sleep -Milliseconds 500
    Shot 'C:\px-signup\b9.png'
    $lines += "tab4_typed"
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii
