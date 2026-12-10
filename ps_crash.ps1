$out = 'C:\px-signup\crash.txt'
$lines = @()
$proc = @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue)
$lines += "running=" + $proc.Count
foreach ($p in $proc) { $lines += ("pid=" + $p.Id + " start=" + $p.StartTime) }
$f = Get-ChildItem $env:LOCALAPPDATA\Roblox\logs\*.log -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($f) {
    $lines += "log=" + $f.Name + " size=" + $f.Length
    $lines += "--- tail 25 ---"
    $lines += (Get-Content $f.FullName -Tail 25)
    $lines += "--- crash markers ---"
    $lines += (Get-Content $f.FullName -Tail 400 | Select-String -Pattern 'crash|Error|exception|Shutdown|destroy|fatal' -CaseSensitive:$false | Select-Object -Last 12 | ForEach-Object { $_.Line })
}
$dump = Get-ChildItem "$env:LOCALAPPDATA\Roblox\logs" -Filter "*.dmp" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 3
foreach ($d in $dump) { $lines += ("dmp=" + $d.Name + " " + $d.LastWriteTime + " " + $d.Length) }
$lines | Out-File $out -Encoding ascii
