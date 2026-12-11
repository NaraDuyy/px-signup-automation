$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
$out = & $a -s $d shell getevent -pl 2>&1
$out | Select-Object -First 60 | ForEach-Object { "  " + $_ }
