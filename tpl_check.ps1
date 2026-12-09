$t = 'C:\Users\ADMIN\AppData\Local\Roblox\UniversalApp\WebView2-instances\ultraHudson24Phoenix\EBWebView'
"tpl_exists=" + (Test-Path $t)
if (Test-Path $t) {
    $sz = (Get-ChildItem $t -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
    "tpl_mb=" + [Math]::Round($sz / 1MB, 1)
    "tpl_files=" + @(Get-ChildItem $t -Recurse -File -ErrorAction SilentlyContinue).Count
}
"temp_dir=" + $env:TEMP
"old_profiles=" + @(Get-ChildItem $env:TEMP -Directory -Filter 'live_*' -ErrorAction SilentlyContinue).Count
