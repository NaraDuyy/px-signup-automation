$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Drawing
$out = 'C:\px-signup\fixnet.txt'
$lines = @()
# stop the dead forwarder and start a fresh one (it pins a new line from proxy.txt)
$fw = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'proxy_fwd' })
$lines += "fw_kill=" + $fw.Count
foreach ($x in $fw) { Stop-Process -Id $x.ProcessId -Force }
Start-Sleep -Seconds 2
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd.exe /c ""C:\Program Files\Python313\python.exe" C:\px-signup\proxy_fwd.py > C:\px-signup\fwd.log 2>&1"' }
$lines += "fw_rc=" + $r.ReturnValue
Start-Sleep -Seconds 6
$lines += "fw_upstream=" + ((Get-Content C:\px-signup\fwd.log -ErrorAction SilentlyContinue | Select-Object -First 1))
$lines += "listen=" + @(Get-NetTCPConnection -LocalPort 8888 -State Listen -ErrorAction SilentlyContinue).Count
$code = & curl.exe -s -o NUL -w "%{http_code}" --max-time 15 -x http://127.0.0.1:8888 https://www.roblox.com/
$lines += "via_fwd_code=" + $code
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 5
$env:HTTP_PROXY = 'http://127.0.0.1:8888'
$env:HTTPS_PROXY = 'http://127.0.0.1:8888'
$env:http_proxy = 'http://127.0.0.1:8888'
$env:https_proxy = 'http://127.0.0.1:8888'
$exe = Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-2366ba214ec740ca\RobloxPlayerBeta.exe'
$p = Start-Process -FilePath $exe -PassThru
$lines += "player_pid=" + $p.Id
Start-Sleep -Seconds 55
$lines += "alive=" + [bool](Get-Process -Id $p.Id -ErrorAction SilentlyContinue)
$f = Get-ChildItem $env:LOCALAPPDATA\Roblox\logs\*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$t = Get-Content $f.FullName -Tail 800
$lines += "log=" + $f.Name
$lines += "flags_ok=" + @($t | Select-String -Pattern 'Successfully loaded flags').Count
$lines += "netfail=" + @($t | Select-String -Pattern 'NetFail|ConnectFail').Count
$lines += "http200=" + @($t | Select-String -Pattern 'status:200').Count
Add-Type -AssemblyName System.Drawing
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\p_net.png')
$g.Dispose(); $b.Dispose()
$lines | Out-File $out -Encoding ascii
