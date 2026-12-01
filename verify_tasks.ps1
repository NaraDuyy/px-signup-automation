# Fire each task once and report its last result (0 = finished OK).
foreach ($n in 'px-rental-sync','px-rental-import','px-stocker-sync') {
    schtasks /run /tn $n | Out-Null
}
Start-Sleep -Seconds 150
foreach ($n in 'px-rental-sync','px-rental-import','px-stocker-sync') {
    $i = Get-ScheduledTaskInfo -TaskName $n
    "$n result=" + $i.LastTaskResult + " last=" + $i.LastRunTime + " next=" + $i.NextRunTime
}
