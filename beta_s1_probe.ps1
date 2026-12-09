$log = 'C:\px-signup\beta_s1.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 3
$env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = '--remote-debugging-port=9333'
$exe = (Get-ChildItem 'C:\Program Files\Roblox\Versions\*\RobloxPlayerBeta.exe' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
Start-Process -FilePath $exe -ErrorAction SilentlyContinue
Start-Sleep -Seconds 35
"player=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count | Out-File $log -Append -Encoding ascii
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | ForEach-Object {
    "win=[" + $_.MainWindowTitle + "] sess=" + $_.SessionId + " mem_mb=" + [Math]::Round($_.WorkingSet64/1MB) | Out-File $log -Append -Encoding ascii
}
$wv = Get-CimInstance Win32_Process -Filter "Name='msedgewebview2.exe'" -ErrorAction SilentlyContinue |
      Where-Object { $_.CommandLine -match 'UniversalApp' }
"app_wv2=" + @($wv).Count | Out-File $log -Append -Encoding ascii
foreach ($w in ($wv | Select-Object -First 2)) {
    $c = $w.CommandLine -replace '"', ''
    "has_port=" + ($c -match 'remote-debugging-port') | Out-File $log -Append -Encoding ascii
    $c.Substring(0, [Math]::Min(400, $c.Length)) | Out-File $log -Append -Encoding ascii
}
try {
    $r = Invoke-WebRequest 'http://127.0.0.1:9333/json/version' -TimeoutSec 6 -UseBasicParsing
    "cdp=up " + $r.StatusCode | Out-File $log -Append -Encoding ascii
} catch {
    "cdp=down" | Out-File $log -Append -Encoding ascii
}
"done" | Out-File $log -Append -Encoding ascii
