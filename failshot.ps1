$ErrorActionPreference = 'SilentlyContinue'
$rows = Import-Csv 'C:\px-signup\farm_loop.csv'
$f = @($rows | Where-Object { $_.status -eq 'FAIL' })
'fail_count=' + $f.Count
$last = $f | Select-Object -Last 1
'last_fail=' + $last.ts + ' ' + $last.name + ' idx=' + $last.idx + ' ' + $last.note
$idx = [int]$last.idx
$dev = '127.0.0.1:' + (5555 + 2 * $idx)
'dev=' + $dev
(& 'C:\LDPlayer\LDPlayer9\adb.exe' connect $dev) | Out-Null
(& 'C:\LDPlayer\LDPlayer9\adb.exe' -s $dev shell screencap -p /sdcard/f.png) | Out-Null
$dst = "C:\px-signup\shots\fail_$idx.png"
(& 'C:\LDPlayer\LDPlayer9\adb.exe' -s $dev pull /sdcard/f.png $dst) | Out-Null
$d = [System.IO.File]::ReadAllBytes($dst)
'png_bytes=' + $d.Length
'res=' + (((& 'C:\Program Files\Python313\python.exe' -c "import struct;d=open(r'$dst','rb').read(33);print(struct.unpack('>II',d[16:24]))") -join ''))
'apps=' + ((((& 'C:\LDPlayer\LDPlayer9\adb.exe' -s $dev shell dumpsys window windows) | Select-String 'mCurrentFocus') -join ' ').Trim())
'--- totals ---'
$done = @($rows | Where-Object { $_.status -in @('VERIFIED','CREATED_UNVERIFIED','FAIL','RELAY_FAIL') })
'verified=' + @($done | Where-Object { $_.status -eq 'VERIFIED' }).Count + ' unverified=' + @($done | Where-Object { $_.status -eq 'CREATED_UNVERIFIED' }).Count + ' fail=' + @($done | Where-Object { $_.status -in @('FAIL','RELAY_FAIL') }).Count + ' attempts=' + $done.Count
