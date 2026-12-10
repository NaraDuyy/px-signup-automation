$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\v750c.txt'
$lines = @()
Add-Type -AssemblyName System.Drawing
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 6
$env:HTTP_PROXY = 'http://127.0.0.1:8888'
$env:HTTPS_PROXY = 'http://127.0.0.1:8888'
$exe = 'C:\Program Files\Roblox\Versions\version-70bb79661b974de9\RobloxPlayerBeta.exe'
$p = Start-Process -FilePath $exe -PassThru
$lines += "pid=" + $p.Id
Start-Sleep -Seconds 35
$lines += "running=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$procs = @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue)
foreach ($pr in $procs) {
    $lines += "proc " + $pr.Id + " path=" + $pr.Path
}
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\vz1.png')
$g.Dispose(); $b.Dispose()
$log = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter '*_last.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines += "log=" + $log.Name
$lines += (Get-Content $log.FullName -Tail 300 -ErrorAction SilentlyContinue | Select-String -Pattern 'HttpError|ConnectFail|flag' | Select-Object -Last 4 | ForEach-Object { $_.Line })
$lines | Out-File $out -Encoding ascii
