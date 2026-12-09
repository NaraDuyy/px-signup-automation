$log = 'C:\px-signup\beta_app.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3
$v = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\Versions') -Directory -ErrorAction SilentlyContinue |
     Sort-Object LastWriteTime -Descending | Select-Object -First 1
"verdir=" + $v.FullName | Out-File $log -Append -Encoding ascii
$exe = Join-Path $v.FullName 'RobloxPlayerBeta.exe'
"exe_exists=" + (Test-Path $exe) | Out-File $log -Append -Encoding ascii
if (-not (Test-Path $exe)) { "abort" | Out-File $log -Append -Encoding ascii; exit 1 }
$env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = '--remote-debugging-port=9333'
Start-Process -FilePath $exe -ErrorAction SilentlyContinue
Start-Sleep -Seconds 40
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue
"player=" + @($p).Count | Out-File $log -Append -Encoding ascii
foreach ($x in $p) { "  pid=" + $x.Id + " sess=" + $x.SessionId + " title=[" + $x.MainWindowTitle + "] mem_mb=" + [Math]::Round($x.WorkingSet64/1MB) | Out-File $log -Append -Encoding ascii }
$wv = Get-CimInstance Win32_Process -Filter "Name='msedgewebview2.exe'" -ErrorAction SilentlyContinue |
      Where-Object { $_.CommandLine -match 'WebView2-instances' }
"app_wv2=" + @($wv).Count | Out-File $log -Append -Encoding ascii
foreach ($w in ($wv | Select-Object -First 2)) {
    $c = $w.CommandLine -replace '"', ''
    "  pid=" + $w.ProcessId + " has_port=" + ($c -match 'remote-debugging-port') | Out-File $log -Append -Encoding ascii
    $c.Substring(0, [Math]::Min(260, $c.Length)) | Out-File $log -Append -Encoding ascii
}
try {
    $r = Invoke-WebRequest 'http://127.0.0.1:9333/json/list' -TimeoutSec 6 -UseBasicParsing
    "cdp=up targets=" + (($r.Content | ConvertFrom-Json) | Measure-Object).Count | Out-File $log -Append -Encoding ascii
    $r.Content.Substring(0, [Math]::Min(400, $r.Content.Length)) | Out-File $log -Append -Encoding ascii
} catch {
    "cdp=down" | Out-File $log -Append -Encoding ascii
}
try {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing
    $b = New-Object Drawing.Bitmap 1920, 1080
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(0, 0, 0, 0, $b.Size)
    $b.Save('C:\px-signup\beta_app.png')
    $g.Dispose(); $b.Dispose()
    "shot=ok" | Out-File $log -Append -Encoding ascii
} catch {
    "shot_err" | Out-File $log -Append -Encoding ascii
}
