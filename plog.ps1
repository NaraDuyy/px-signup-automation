$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\plog.txt'
$f = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Roblox\logs') -Filter *.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$lines = @()
$lines += "file=" + $f.Name + "  size=" + [Math]::Round($f.Length / 1MB, 1) + "MB  mtime=" + $f.LastWriteTime
$tail = Get-Content $f.FullName -Tail 400
$pat = 'signup|SignUp|Sign Up|OpenSign|challenge|captcha|HTTP|POST |GET |Http|Failed|error|Error'
$hits = @($tail | Select-String -Pattern $pat)
$lines += "hits_in_last400=" + $hits.Count
$lines += ($hits | Select-Object -Last 25 | ForEach-Object { $t = $_.Line.Trim(); if ($t.Length -gt 160) { $t = $t.Substring(0, 160) }; $t })
$lines | Out-File $out -Encoding ascii
