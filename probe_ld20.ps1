$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- vbox procs ---"
Get-Process Ld9BoxHeadless,dnplayer -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.ProcessName + " " + $_.Id + " sess=" + $_.SessionId }
"--- netstat listening (host) ---"
(netstat -ano | Select-String -Pattern 'LISTENING' | Select-String -Pattern ':(6\d\d\d\d|5\d\d\d)\s') | ForEach-Object { "  " + $_.Line.Trim() }
"--- adb connect guest ---"
foreach ($t in '172.16.1.81:5555','172.16.1.81:5556','127.0.0.1:5555','127.0.0.1:5557') {
    $o = & "$ld\adb.exe" connect $t 2>&1
    "  $t -> " + ($o -join ' ')
}
& "$ld\adb.exe" devices
"--- if any device, props ---"
$dl = (& "$ld\adb.exe" devices) | Select-String -Pattern 'device$'
foreach ($d in $dl) {
    $sn = ($d.Line -split '\s+')[0]
    "  DEV $sn boot=" + ((& "$ld\adb.exe" -s $sn shell getprop sys.boot_completed) -join '') + " rel=" + ((& "$ld\adb.exe" -s $sn shell getprop ro.build.version.release) -join '')
}
