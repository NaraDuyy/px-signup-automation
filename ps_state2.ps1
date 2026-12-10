$ErrorActionPreference = 'SilentlyContinue'
Add-Type -Path 'C:\px-signup\ui2.dll'
Add-Type -AssemblyName System.Drawing
$out = 'C:\px-signup\st2.txt'
$lines = @()
$lines += "py_vgsrv=" + ((Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -like '*vg_srv.py*' }) | Measure-Object).Count
$lines += "ps_hosts=" + ((Get-Process powershell -ErrorAction SilentlyContinue) | Measure-Object).Count
$lines += "roblox=" + ((Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue) | Measure-Object).Count
$lines += "cmd=" + ((Get-Process cmd -ErrorAction SilentlyContinue) | Measure-Object).Count
Get-Process cmd -ErrorAction SilentlyContinue | Stop-Process -Force
[UI]::HideConsoles() | Out-Null
$lines += "fg=" + [UI]::Activate('WINDOWSCLIENT')
Start-Sleep -Milliseconds 500
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\st2.png')
$g.Dispose(); $b.Dispose()
$lines | Out-File $out -Encoding ascii
