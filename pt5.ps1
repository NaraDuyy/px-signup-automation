$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5619'
$U = 'ptmap' + (Get-Random -Minimum 1000 -Maximum 9999)
$P = 'Px' + [guid]::NewGuid().ToString('N').Substring(0, 10)
& $adm connect $d 2>&1 | Out-Null
for ($i = 1; $i -le 25; $i++) {
    & $adm -s $d shell input swipe 563 900 563 984 500 2>&1 | Out-Null
    Start-Sleep -Milliseconds 1500
}
Start-Sleep -Seconds 1
& $adm -s $d shell screencap -p /sdcard/y3.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/y3.png 'C:\px-signup\shots\py3.png' 2>&1 | Out-Null
& $adm -s $d shell input tap 360 1136 2>&1 | Out-Null
Start-Sleep -Seconds 4
& $adm -s $d shell input tap 360 393 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell input text $U 2>&1 | Out-Null
Start-Sleep -Seconds 1
& $adm -s $d shell input keyevent 4 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell input tap 360 509 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell input text $P 2>&1 | Out-Null
Start-Sleep -Seconds 1
& $adm -s $d shell input keyevent 4 2>&1 | Out-Null
Start-Sleep -Seconds 2
& $adm -s $d shell screencap -p /sdcard/y4.png 2>&1 | Out-Null
& $adm -s $d pull /sdcard/y4.png 'C:\px-signup\shots\py4.png' 2>&1 | Out-Null
"user=$U pwlen=$($P.Length)"
