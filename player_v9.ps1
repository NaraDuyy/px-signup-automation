$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\pg9.txt'
$lines = @()
$exe = Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-2366ba214ec740ca\RobloxPlayerBeta.exe'
$lines += "exe=" + $exe + " exists=" + (Test-Path $exe)
$logdir = Join-Path $env:LOCALAPPDATA 'Roblox\logs'
$before = (Get-ChildItem $logdir -Filter *.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1).Name
$lines += "log_before=" + $before
$line = (Get-Content 'C:\px-signup\proxy.txt' | Where-Object { $_.Trim().Length -gt 10 } | Select-Object -First 1).Trim()
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 4
$env:HTTP_PROXY = $line
$env:HTTPS_PROXY = $line
$env:http_proxy = $line
$env:https_proxy = $line
$proc = Start-Process -FilePath $exe -PassThru
$lines += "pid=" + $proc.Id
Start-Sleep -Seconds 45
$still = Get-Process -Id $proc.Id -ErrorAction SilentlyContinue
$lines += "alive=" + [bool]$still
$f = Get-ChildItem $logdir -Filter *.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines += "log_after=" + $f.Name + "  mtime=" + $f.LastWriteTime.ToString('HH:mm:ss')
$tail = Get-Content $f.FullName -Tail 500
$lines += "status200=" + @($tail | Select-String -Pattern 'status:200').Count
$lines += "status401=" + @($tail | Select-String -Pattern 'status:401').Count
$lines += "status403=" + @($tail | Select-String -Pattern 'status:403').Count
$lines += "timeouts=" + @($tail | Select-String -Pattern 'Connection timed out').Count
$lines += "proxy_err=" + @($tail | Select-String -Pattern 'proxy|407').Count
Add-Type -AssemblyName System.Drawing
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\p_app9.png')
$g.Dispose(); $b.Dispose()
$lines | Out-File $out -Encoding ascii
