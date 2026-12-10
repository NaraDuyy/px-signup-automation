$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\pcdp.txt'
$lines = @()
# 1) drop the e51378c tree's fleet, bring the current build back
$py = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'run_cdp_live' })
$lines += "old_py_stop=" + $py.Count
foreach ($x in $py) { Stop-Process -Id $x.ProcessId -Force }
$cm = @(Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" | Where-Object { $_.CommandLine -match 'cdp_loop|old513' })
foreach ($x in $cm) { Stop-Process -Id $x.ProcessId -Force }
Start-Sleep -Seconds 2
Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 6
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd.exe /c C:\px-signup\cdp_loop_tpl10b.bat' }
$lines += "fleet_rc=" + $r.ReturnValue + " pid=" + $r.ProcessId
# 2) make sure the local forwarder is alive
$l = @(Get-NetTCPConnection -LocalPort 8888 -State Listen -ErrorAction SilentlyContinue)
$lines += "fwd_listen=" + $l.Count
if ($l.Count -eq 0) {
    $rf = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd.exe /c ""C:\Program Files\Python313\python.exe" C:\px-signup\proxy_fwd.py > C:\px-signup\fwd.log 2>&1"' }
    $lines += "fwd_rc=" + $rf.ReturnValue
    Start-Sleep -Seconds 5
}
# 3) launch the Player with a remote-debugging port for its embedded WebView2
$env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = '--remote-debugging-port=9333'
$env:HTTP_PROXY = 'http://127.0.0.1:8888'
$env:HTTPS_PROXY = 'http://127.0.0.1:8888'
$env:http_proxy = 'http://127.0.0.1:8888'
$env:https_proxy = 'http://127.0.0.1:8888'
$exe = Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-2366ba214ec740ca\RobloxPlayerBeta.exe'
$p = Start-Process -FilePath $exe -PassThru
$lines += "player_pid=" + $p.Id
Start-Sleep -Seconds 40
$lines += "player_alive=" + [bool](Get-Process -Id $p.Id -ErrorAction SilentlyContinue)
$ports = @(Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 9330 -and $_.LocalPort -le 9340 })
$lines += "ports_933x=" + (($ports | ForEach-Object { $_.LocalPort }) -join ',')
try {
    $j = Invoke-WebRequest -UseBasicParsing -Uri 'http://127.0.0.1:9333/json/list' -TimeoutSec 6
    $lines += "cdp_ok=" + $j.StatusCode
    $lines += "cdp_body=" + $j.Content.Substring(0, [Math]::Min(600, $j.Content.Length))
} catch {
    $lines += "cdp_err=" + $_.Exception.Message
}
Add-Type -AssemblyName System.Drawing
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\p_cdp.png')
$g.Dispose(); $b.Dispose()
$lines | Out-File $out -Encoding ascii
