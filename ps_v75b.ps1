$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\v750b.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 5
$env:HTTP_PROXY = 'http://127.0.0.1:8888'
$env:HTTPS_PROXY = 'http://127.0.0.1:8888'
$exe = 'C:\Program Files\Roblox\Versions\version-70bb79661b974de9\RobloxPlayerBeta.exe'
$lines += "exists=" + (Test-Path $exe)
$p = Start-Process -FilePath $exe -PassThru
$lines += "pid=" + $p.Id
Start-Sleep -Seconds 40
$lines += "running=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\v75.png')
$g.Dispose(); $b.Dispose()
$log = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter '*_last.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines += "log=" + $log.Name
$lines += 'log_tail:'
$lines += (Get-Content $log.FullName -Tail 400 -ErrorAction SilentlyContinue | Select-String -Pattern 'https://|HttpError|verif|signup|create' | Select-Object -Last 12 | ForEach-Object { $_.Line })
$lines | Out-File $out -Encoding ascii
