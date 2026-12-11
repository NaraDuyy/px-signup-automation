$ErrorActionPreference = 'SilentlyContinue'
$t = 'C:\px-signup\apk_tail.bin'
if (Test-Path $t) { "tail_bytes=" + (Get-Item $t).Length } else { "tail_missing" }
"apk_bytes=" + (Get-Item 'C:\px-signup\roblox.apk').Length
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a connect $d | Out-Null
"--- store packages ---"
$pk = & $a -s $d shell pm list packages
$pk | Select-String -Pattern 'vending' | ForEach-Object { "  " + $_.Line }
$pk | Select-String -Pattern 'ldstore|ldapp|google.android.gsf|market' | ForEach-Object { "  " + $_.Line }
"--- counts ---"
"total_pkgs=" + ($pk | Measure-Object).Count
