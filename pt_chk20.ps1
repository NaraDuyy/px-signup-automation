$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
'boxes=' + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
'row20=' + (((& $ld list2 2>&1) | Where-Object { $_ -match '^20,' }))
'devs=' + (((& $adm devices 2>&1) -join ' | ').Trim())
