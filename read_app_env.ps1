"player_running=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
Get-CimInstance Win32_Process -Filter "Name='RobloxPlayerBeta.exe'" -ErrorAction SilentlyContinue |
    ForEach-Object { "player_args=" + $_.CommandLine }
$wv = Get-CimInstance Win32_Process -Filter "Name='msedgewebview2.exe'" -ErrorAction SilentlyContinue |
      Where-Object { $_.CommandLine -match 'UniversalApp|Roblox' }
"app_webview2_procs=" + @($wv).Count
$wv | Select-Object -First 2 | ForEach-Object {
    "  " + ($_.CommandLine -replace '"', '')
}
"---universalapp files---"
Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\UniversalApp') -File -ErrorAction SilentlyContinue |
    Select-Object -First 8 -ExpandProperty Name
"---local state ua---"
$ls = Join-Path $env:LOCALAPPDATA 'Roblox\UniversalApp\WebView2-instances\ultraHudson24Phoenix\EBWebView\Local State'
if (Test-Path $ls) {
    $j = Get-Content $ls -Raw | ConvertFrom-Json
    "ls_keys=" + ($j.PSObject.Properties.Name -join ',')
    if ($j.browser) { "ls_browser_keys=" + ($j.browser.PSObject.Properties.Name -join ',') }
}
