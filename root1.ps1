$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5595'
& $adm connect $d 2>&1 | Out-Null
"root_out=" + (((& $adm -s $d root 2>&1) -join ' ').Trim())
Start-Sleep -Seconds 6
& $adm connect $d 2>&1 | Out-Null
"id_out=" + (((& $adm -s $d shell id 2>&1) -join ' ').Trim())
"remount_out=" + (((& $adm -s $d remount 2>&1) -join ' ').Trim())
"buildprop_rw=" + (((& $adm -s $d shell "mount | grep -w /system" 2>&1) -join ' ').Trim())
"cur_sf=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
& $adm -s $d shell "echo ro.sf.lcd_density=320 >> /system/build.prop" 2>&1 | ForEach-Object { "append=$_" }
"tail=" + (((& $adm -s $d shell "tail -3 /system/build.prop" 2>&1) -join ' ; ').Trim())
