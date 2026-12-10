$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\disc.txt'
$lines = @()
$lines += "== processes"
$lines += (Get-Process | Where-Object { $_.ProcessName -match 'Roblox' } | Select-Object Id, ProcessName, MainWindowTitle, StartTime | Format-Table -AutoSize | Out-String -Width 200)
$lines += "== LOCALAPPDATA\Roblox top"
$lines += (Get-ChildItem "$env:LOCALAPPDATA\Roblox" -Force | Select-Object Mode, Length, Name | Format-Table -AutoSize | Out-String -Width 200)
$lines += "== cookie-ish files"
$lines += (Get-ChildItem "$env:LOCALAPPDATA\Roblox" -Recurse -Force -Include '*ookie*','*.dat','*LocalStorage*' -ErrorAction SilentlyContinue | Select-Object -First 40 FullName, Length | Format-Table -AutoSize | Out-String -Width 250)
$lines += "== LocalStorage tree"
$lines += (Get-ChildItem "$env:LOCALAPPDATA\Roblox\LocalStorage" -Recurse -Force -ErrorAction SilentlyContinue | Select-Object -First 40 FullName, Length | Format-Table -AutoSize | Out-String -Width 250)
$lines += "== Versions"
$lines += (Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Force -ErrorAction SilentlyContinue | Select-Object Name, LastWriteTime | Format-Table -AutoSize | Out-String -Width 200)
$lines | Out-File $out -Encoding ascii
