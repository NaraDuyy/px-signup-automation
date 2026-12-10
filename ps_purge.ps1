$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\purge.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
$killed = 0
$procs = @(Get-CimInstance Win32_Process)
foreach ($p in $procs) {
    $cl = $p.CommandLine
    if (-not $cl) { continue }
    if ($cl -like '*proxy_fwd2.py*') { continue }
    if ($cl -like '*cdp*' -or $cl -like '*webview2_host*' -or $cl -like '*stealth_driver*' -or $cl -like '*run_cdp_live*' -or $cl -like '*.bat*') {
        Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
        $killed++
    }
}
foreach ($n in @('python', 'pythonw')) {
    Get-Process $n -ErrorAction SilentlyContinue | ForEach-Object {
        $cl = (Get-CimInstance Win32_Process -Filter ("ProcessId=" + $_.Id) -ErrorAction SilentlyContinue).CommandLine
        if ($cl -and $cl -notlike '*proxy_fwd2.py*') { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue; $script:killed++ }
    }
}
Get-Process msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 8
$lines += "killed=" + $killed
$lines += "py_left=" + @(Get-Process python -ErrorAction SilentlyContinue).Count
$lines += "wv2_left=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 5
$lines += "after_idle_py=" + @(Get-Process python -ErrorAction SilentlyContinue).Count
$env:HTTP_PROXY = 'http://127.0.0.1:8888'
$env:HTTPS_PROXY = 'http://127.0.0.1:8888'
$exe = Join-Path $env:LOCALAPPDATA 'Roblox/Versions/version-2366ba214ec740ca/RobloxPlayerBeta.exe'
$p = Start-Process -FilePath $exe -PassThru
$lines += "pid=" + $p.Id
Start-Sleep -Seconds 45
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\pg1.png')
$g.Dispose(); $b.Dispose()
$log = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter '*_last.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines += "log=" + $log.Name
$lines += 'recent_errors:'
$lines += (Get-Content $log.FullName -Tail 250 -ErrorAction SilentlyContinue | Select-String -Pattern 'HttpError|error:|Fatal|Verification|signup' | Select-Object -Last 6 | ForEach-Object { $_.Line })
$lines | Out-File $out -Encoding ascii
