$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
(& $a connect $d) | Out-Null
(& $a -s $d shell screencap -p /sdcard/vp1.png) | Out-Null
(& $a -s $d pull /sdcard/vp1.png C:\px-signup\shots\vp1.png) 2>&1 | Out-Null
"shot=" + (Test-Path 'C:\px-signup\shots\vp1.png')
$f = (& $a -s $d shell dumpsys window) | Select-String 'mCurrentFocus|mFocusedApp'
$f
"---- proxy setting ----"
(& $a -s $d shell settings get global http_proxy)
"---- recent app log ----"
(& $a -s $d logcat -d -t 400) | Select-String -Pattern 'signup|SignUp|INIT_|challenge|Challenge|px_|PX|error|Error' | Select-Object -Last 18
