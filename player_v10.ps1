$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\pg10.txt'
$lines = @()
$exe = Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-2366ba214ec740ca\RobloxPlayerBeta.exe'
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 4
$env:HTTP_PROXY = 'http://127.0.0.1:8888'
$env:HTTPS_PROXY = 'http://127.0.0.1:8888'
$env:http_proxy = 'http://127.0.0.1:8888'
$env:https_proxy = 'http://127.0.0.1:8888'
$p = Start-Process -FilePath $exe -PassThru
$lines += "pid=" + $p.Id
Start-Sleep -Seconds 50
$lines += "alive=" + [bool](Get-Process -Id $p.Id -ErrorAction SilentlyContinue)
$f = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter *.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines += "log=" + $f.Name
$tail = Get-Content $f.FullName -Tail 500
$lines += "netfail=" + @($tail | Select-String -Pattern 'NetFail').Count
$lines += "status200=" + @($tail | Select-String -Pattern 'status:200').Count
$lines += "flag_ok=" + @($tail | Select-String -Pattern 'flags loaded|FlagFetching.*success|ReadyForFlagFetch completed').Count
$lines += "app_ready=" + @($tail | Select-String -Pattern 'AppReady|ready for|Starting module: WebView|RobloxApp').Count
$lines += "--- key lines ---"
$lines += ($tail | Select-String -Pattern 'NetFail|status:200|flags|Ready|WebView' | Select-Object -Last 10 | ForEach-Object { $x = $_.Line.Trim(); if ($x.Length -gt 140) { $x = $x.Substring(0,140) }; $x })
Add-Type -AssemblyName System.Drawing
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\p_app10.png')
$g.Dispose(); $b.Dispose()
$lines | Out-File $out -Encoding ascii
