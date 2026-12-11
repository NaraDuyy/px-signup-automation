$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$log = 'C:\px-signup\reclone.log'
function R($m) { Add-Content $log ((Get-Date).ToString('HH:mm:ss') + ' ' + $m) }

$b = ''
for ($i = 0; $i -lt 40; $i++) {
    $b = (& $a -s 127.0.0.1:5559 shell getprop sys.boot_completed) -join ''
    if ($b -match '1') { break }
    Start-Sleep -Seconds 5
}
R "booted=$b"

(& $a -s 127.0.0.1:5559 shell reboot -p) | Out-Null
Start-Sleep -Seconds 20
R ("box_after_poweroff=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count))
Get-CimInstance Win32_Process -Filter "Name='dnplayer.exe'" -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep -Seconds 4
R ("procs_left=" + ((Get-Process dnplayer, Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count))

foreach ($n in @('rb3', 'rb4', 'rb5', 'rb6', 'rb7', 'rb8', 'rb9', 'rb10')) {
    & $ld remove --name $n
    Start-Sleep -Seconds 1
}
R 'removed old clones'
foreach ($i in 3..10) {
    $n = 'rb' + $i
    & $ld copy --name $n --from 2
    Start-Sleep -Seconds 2
    & $ld modify --name $n --cpu 2 --memory 2048
    & $ld modify --name $n --resolution 720,1280,320
    R "created $n rc=$LASTEXITCODE"
}
R 'COPY_DONE'
& $ld list2
