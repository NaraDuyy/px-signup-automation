$root = Join-Path $env:LOCALAPPDATA 'Roblox'
"exists=" + (Test-Path $root)
Get-ChildItem $root -Recurse -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match 'WebView|EBWeb' } |
    Select-Object -First 5 -ExpandProperty FullName
"---cookies---"
Get-ChildItem $root -Recurse -Filter 'Cookies' -ErrorAction SilentlyContinue |
    Select-Object -First 5 -ExpandProperty FullName
"---dirs---"
Get-ChildItem $root -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name
