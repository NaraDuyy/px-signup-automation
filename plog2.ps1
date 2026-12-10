$f = Get-ChildItem $env:LOCALAPPDATA\Roblox\logs\*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$out = 'C:\px-signup\plog2.txt'
$lines = @()
$lines += "log=" + $f.Name + " age_min=" + [int]((Get-Date) - $f.LastWriteTime).TotalMinutes
$t = Get-Content $f.FullName -Tail 600
$lines += "netfail=" + @($t | Select-String -Pattern 'NetFail').Count
$lines += "flags_ok=" + @($t | Select-String -Pattern 'Successfully loaded flags').Count
$lines += "http200=" + @($t | Select-String -Pattern 'status:200').Count
$lines += "--- lines matching error/net/challenge ---"
foreach ($l in ($t | Select-String -Pattern 'NetFail|HttpError|challenge|signup|Loaded|flags')) {
    $lines += "  " + $l.Line
    if ($lines.Count -gt 30) { break }
}
$lines | Out-File $out -Encoding utf8
