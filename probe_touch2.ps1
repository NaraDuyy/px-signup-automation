$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
$out = (& $a -s $d shell getevent -pl 2>&1) -join "`n"
$blocks = $out -split 'add device'
foreach ($b in $blocks) {
    if ($b -match 'ABS') {
        $lines = $b -split "`n"
        ($lines | Select-Object -First 4) | ForEach-Object { "  " + $_.Trim() }
        ($lines | Where-Object { $_ -match 'ABS_MT_POSITION|ABS_MT_TRACKING|ABS_MT_SLOT|0035|0036|0039|ABS \(' }) | Select-Object -First 10 | ForEach-Object { "    " + $_.Trim() }
        "---"
    }
}
