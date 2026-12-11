$ErrorActionPreference = 'SilentlyContinue'
"--- config files ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\config' -Recurse -File | ForEach-Object { "  " + $_.FullName + " " + $_.Length }
"--- grep adb in configs ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms\config' -Recurse -File | ForEach-Object {
    $m = Select-String -Path $_.FullName -Pattern 'adb' -SimpleMatch
    if ($m) { "  FILE " + $_.Name; $m | Select-Object -First 6 | ForEach-Object { "    " + $_.Line.Trim() } }
}
"--- ldplayer settings json/ini ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9' -Filter '*.ini' -File | ForEach-Object { "  " + $_.Name }
