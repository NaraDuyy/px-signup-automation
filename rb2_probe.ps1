$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
& $a -s 127.0.0.1:5559 shell am start -n com.roblox.client/com.roblox.client.startup.ActivitySplash
Start-Sleep -Seconds 12
& $a -s 127.0.0.1:5559 shell screencap -p /sdcard/rb2_now.png
& $a -s 127.0.0.1:5559 pull /sdcard/rb2_now.png C:\px-signup\shots\rb2_now.png
"---- current proxy setting ----"
& $a -s 127.0.0.1:5559 shell settings get global http_proxy
"---- dns check from guest ----"
& $a -s 127.0.0.1:5559 shell ping -c 1 -W 3 8.8.8.8
