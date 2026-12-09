$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\pg8.txt'
$lines = @()
$root = Join-Path $env:LOCALAPPDATA 'Roblox\Versions'
$lines += "--- version dirs ---"
$lines += (Get-ChildItem $root -Directory | ForEach-Object {
    $exe = Join-Path $_.FullName 'RobloxPlayerBeta.exe'
    $ver = ''
    if (Test-Path $exe) { $ver = (Get-Item $exe).VersionInfo.ProductVersion }
    "  " + $_.Name + "  mtime=" + $_.LastWriteTime.ToString('MM-dd HH:mm') + "  ver=" + $ver
})
$lnk = Join-Path $env:LOCALAPPDATA 'Roblox\Roblox.lnk'
if (-not (Test-Path $lnk)) { $lnk = Join-Path $env:APPDATA 'Roblox\Roblox.lnk' }
$sh = New-Object -ComObject WScript.Shell
$t = $sh.CreateShortcut($lnk)
$lines += "lnk=" + $lnk
$lines += "lnk_target=" + $t.TargetPath
$target = $t.TargetPath
if (-not (Test-Path $target)) {
    $target = Join-Path $root 'version-ddf602d9cfe44005\RobloxPlayerBeta.exe'
}
$line = (Get-Content 'C:\px-signup\proxy.txt' | Where-Object { $_.Trim().Length -gt 10 } | Select-Object -First 1).Trim()
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 4
$env:HTTP_PROXY = $line
$env:HTTPS_PROXY = $line
$lines += "launch_target=" + $target + "  exists=" + (Test-Path $target)
Start-Process -FilePath $target
Start-Sleep -Seconds 45
$f = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter *.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines += "logfile=" + $f.Name
$tail = Get-Content $f.FullName -Tail 400
$lines += "status200=" + @($tail | Select-String -Pattern 'status:200').Count
$lines += "status401=" + @($tail | Select-String -Pattern 'status:401').Count
$lines += "status403=" + @($tail | Select-String -Pattern 'status:403').Count
$lines += "timeouts=" + @($tail | Select-String -Pattern 'Connection timed out').Count
$lines += "challenge=" + @($tail | Select-String -Pattern 'challenge').Count
$lines += "--- sample ---"
$lines += ($tail | Select-String -Pattern 'status:2|challenge|signup' | Select-Object -Last 6 | ForEach-Object { $x = $_.Line.Trim(); if ($x.Length -gt 150) { $x = $x.Substring(0,150) }; $x })
Add-Type -AssemblyName System.Drawing
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\p_app8.png')
$g.Dispose(); $b.Dispose()
$lines | Out-File $out -Encoding ascii
