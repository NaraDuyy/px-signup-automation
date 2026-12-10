$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\boot3.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
# kill every python except the ones we are about to start
Get-Process python -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Get-Process pythonw -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
$py = 'C:\Program Files\Python313\python.exe'
$fwd = Start-Process -FilePath $py -ArgumentList 'C:\px-signup\proxy_fwd3.py' -WindowStyle Hidden -PassThru
$lines += "fwd_pid=" + $fwd.Id
Start-Sleep -Seconds 6
$lines += "fwd_alive=" + @(Get-Process -Id $fwd.Id -ErrorAction SilentlyContinue).Count
foreach ($u in @('https://www.roblox.com/', 'https://clientsettingscdn.roblox.com/v2/client-version/WindowsPlayer', 'https://apis.roblox.com/user-heartbeats-api/ping')) {
    $r = & curl.exe -s -o NUL -w "%{http_code}" --max-time 25 -x http://127.0.0.1:8888 $u 2>&1
    $lines += ("probe " + $u + " -> " + $r)
}
$lines += 'fwd_log:'
$lines += (Get-Content 'C:\px-signup\fwd3.log' -Tail 12 -ErrorAction SilentlyContinue)
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 4
$env:HTTP_PROXY = 'http://127.0.0.1:8888'
$env:HTTPS_PROXY = 'http://127.0.0.1:8888'
$exe = Join-Path $env:LOCALAPPDATA 'Roblox/Versions/version-2366ba214ec740ca/RobloxPlayerBeta.exe'
$p = Start-Process -FilePath $exe -PassThru
$lines += "app_pid=" + $p.Id
Start-Sleep -Seconds 40
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\bt1.png')
$g.Dispose(); $b.Dispose()
$log = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter '*_last.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines += "log=" + $log.Name
$lines += (Get-Content $log.FullName -Tail 300 -ErrorAction SilentlyContinue | Select-String -Pattern 'flag|ConnectFail|HttpError|signup|Error \[' | Select-Object -Last 8 | ForEach-Object { $_.Line })
$lines | Out-File $out -Encoding ascii
