$ErrorActionPreference = 'SilentlyContinue'
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
"--- list2 ---"
(& $lc list2) | ForEach-Object { "  " + $_ }
"--- list ---"
(& $lc list) | ForEach-Object { "  " + $_ }
