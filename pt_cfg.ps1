$out = 'C:\px-signup\cfg.txt'
'' | Set-Content $out
function A($m) { Add-Content $out $m }
$cfgs = Get-ChildItem 'C:\LDPlayer\LDPlayer9' -Recurse -Filter '*.config' -Depth 2 -ErrorAction SilentlyContinue
foreach ($c in $cfgs) {
    $l = (Select-String -Path $c.FullName -Pattern 'adbDebug|playerName' -ErrorAction SilentlyContinue | Select-Object -First 2 | ForEach-Object { $_.Line.Trim() }) -join ' | '
    A ($c.FullName + ' :: ' + $l)
}
(Get-Content $out -Raw)
