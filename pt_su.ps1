$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5589'
(& $a connect $d) | Out-Null
'su=' + ((& $a -s $d shell "su -c id 2>&1") -join ' ')
foreach ($i in @(2,17,20)) {
    $p = "C:\LDPlayer\LDPlayer9\vms\config\leidian$i.config"
    if (Test-Path $p) {
        $j = Get-Content $p -Raw | ConvertFrom-Json
        $idx = "leidian$i root=" + $j.basicSettings.rootPermission + " adb=" + $j.basicSettings.adbDebug + " res=" + $j.advancedSettings.resolution
        $idx
    } else { "leidian$i missing" }
}
