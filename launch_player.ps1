$env:WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS = '--remote-debugging-port=9333'
$exe = (Get-ChildItem 'C:\Program Files\Roblox\Versions\*\RobloxPlayerBeta.exe' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
"exe=$exe"
if (-not $exe) { exit 1 }
$p = Start-Process -FilePath $exe -PassThru -ErrorAction SilentlyContinue
"pid=" + $p.Id
Start-Sleep -Seconds 18
try {
    $v = (Invoke-WebRequest 'http://127.0.0.1:9333/json/version' -TimeoutSec 8 -UseBasicParsing).Content
    "cdp_up " + $v.Substring(0, [Math]::Min(150, $v.Length))
} catch {
    "cdp_fail " + $_.Exception.Message
}
try {
    $l = (Invoke-WebRequest 'http://127.0.0.1:9333/json/list' -TimeoutSec 8 -UseBasicParsing).Content
    $t = $l | ConvertFrom-Json
    "targets=" + @($t).Count
    $t | ForEach-Object { "  " + $_.type + " | " + $_.url.Substring(0, [Math]::Min(70, $_.url.Length)) }
} catch {
    "list_fail " + $_.Exception.Message
}
