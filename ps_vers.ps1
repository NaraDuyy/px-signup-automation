$out = 'C:\px-signup\vers.txt'
$lines = @()
$dirs = @()
$dirs += Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Directory -ErrorAction SilentlyContinue
$dirs += Get-ChildItem "C:\Program Files (x86)\Roblox\Versions" -Directory -ErrorAction SilentlyContinue
$dirs += Get-ChildItem "C:\Program Files\Roblox\Versions" -Directory -ErrorAction SilentlyContinue
foreach ($d in $dirs) {
    $exe = Join-Path $d.FullName 'RobloxPlayerBeta.exe'
    if (Test-Path $exe) {
        $v = (Get-Item $exe).VersionInfo.FileVersion
        $lines += ("dir=" + $d.FullName + " ver=" + $v + " mtime=" + (Get-Item $exe).LastWriteTime)
    }
}
$lines += "--- newest logs ---"
Get-ChildItem "$env:LOCALAPPDATA\Roblox\logs\*.log" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 4 | ForEach-Object {
    $lines += ($_.Name + " " + $_.LastWriteTime + " " + $_.Length)
}
$lines | Out-File $out -Encoding ascii
