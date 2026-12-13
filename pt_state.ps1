$out = 'C:\px-signup\state.txt'
'' | Set-Content $out
function A($m) { Add-Content $out $m }
$lc = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
A ('boxes=' + (@(Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue)).Count + ' players=' + (@(Get-Process dnplayer -ErrorAction SilentlyContinue)).Count)
A '--- ldconsole list2 (index, name, top, running) ---'
$l = (& $lc list2 2>&1)
A (($l | Select-Object -First 30) -join "`r`n")
A '--- adb devices ---'
A (((& $a devices 2>&1) -join "`r`n"))
A '--- shots on disk ---'
A (((Get-ChildItem 'C:\px-signup\shots\os17_*.png' -ErrorAction SilentlyContinue | ForEach-Object { $_.Name + ' ' + $_.Length + ' ' + $_.LastWriteTime.ToString('MM-dd HH:mm:ss') }) -join "`r`n"))
A '--- pt20_17 tail ---'
A (((Get-Content 'C:\px-signup\pt20_17.out' -Tail 8 -ErrorAction SilentlyContinue)) -join "`r`n")
(Get-Content $out -Raw)
