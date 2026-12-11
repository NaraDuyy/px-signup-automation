$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5559'
"wm_size=" + ((& $a -s $d shell wm size) -join '')
"density=" + ((& $a -s $d shell wm density) -join '')
& cmd.exe /c ("`"" + $a + "`" -s " + $d + " exec-out screencap -p > C:\px-signup\s2.png")
"shot_bytes=" + (Get-Item 'C:\px-signup\s2.png').Length
"focused=" + ((& $a -s $d shell dumpsys window | Select-String -Pattern 'mCurrentFocus' | Select-Object -First 1) -join '')
