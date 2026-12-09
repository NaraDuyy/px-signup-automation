Get-Process RobloxPlayerBeta, msedgewebview2 -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -eq 'RobloxPlayerBeta' } | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
$env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = '--remote-debugging-port=9333'
$exe = (Get-ChildItem 'C:\Program Files\Roblox\Versions\*\RobloxPlayerBeta.exe' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
"exe=" + $exe
$p = Start-Process -FilePath $exe -PassThru -ErrorAction SilentlyContinue
"pid=" + $p.Id
Start-Sleep -Seconds 30
$wv = Get-CimInstance Win32_Process -Filter "Name='msedgewebview2.exe'" -ErrorAction SilentlyContinue |
      Where-Object { $_.CommandLine -match 'UniversalApp' }
"app_wv2=" + @($wv).Count
$wv | Select-Object -First 1 | ForEach-Object {
    $c = $_.CommandLine -replace '"', ''
    "args_has_port=" + ($c -match 'remote-debugging-port')
    "args_sample=" + $c.Substring(0, [Math]::Min(420, $c.Length))
}
try {
    $v = (Invoke-WebRequest 'http://127.0.0.1:9333/json/version' -TimeoutSec 6 -UseBasicParsing).Content
    "cdp9322=up"
} catch {
    "cdp9322=down " + $_.Exception.Message.Substring(0, [Math]::Min(60, $_.Exception.Message.Length))
}
"player_alive=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
