$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
$U = 'ptldz' + (Get-Random -Minimum 100000 -Maximum 999999)
Set-Content 'C:\px-signup\pt_last.txt' -Value ($U + ' PENDING') -Encoding ASCII
& $adm connect $d 2>&1 | Out-Null
& $adm -s $d shell am force-stop com.roblox.client 2>&1 | Out-Null
& $adm -s $d shell pm clear com.roblox.client 2>&1 | Out-Null
Start-Sleep -Seconds 3
& $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
Start-Sleep -Seconds 45
& $adm -s $d shell input tap 360 1024 2>&1 | Out-Null
Start-Sleep -Seconds 6
for ($i = 1; $i -le 15; $i++) {
    & $adm -s $d shell input swipe 563 1000 563 780 100 2>&1 | Out-Null
    Start-Sleep -Milliseconds 1100
}
Start-Sleep -Seconds 2
& $adm -s $d shell input tap 185 984 2>&1 | Out-Null
Start-Sleep -Milliseconds 1200
& $adm -s $d shell input tap 396 984 2>&1 | Out-Null
Start-Sleep -Milliseconds 1500
& $adm -s $d shell screencap -p /sdcard/h0.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/h0.png 'C:\px-signup\shots\ph0.png' 2>&1 | Out-Null
& $adm -s $d shell input tap 360 1136 2>&1 | Out-Null
Start-Sleep -Seconds 5
& $adm -s $d shell screencap -p /sdcard/h1.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/h1.png 'C:\px-signup\shots\ph1.png' 2>&1 | Out-Null
& $adm -s $d shell input tap 360 393 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell input text $U 2>&1 | Out-Null
Start-Sleep -Seconds 1
& $adm -s $d shell input keyevent 4 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell screencap -p /sdcard/h2.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/h2.png 'C:\px-signup\shots\ph2.png' 2>&1 | Out-Null
& $adm -s $d shell input tap 360 657 2>&1 | Out-Null
Start-Sleep -Seconds 10
& $adm -s $d shell screencap -p /sdcard/h3.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/h3.png 'C:\px-signup\shots\ph3.png' 2>&1 | Out-Null
"user=$U"
