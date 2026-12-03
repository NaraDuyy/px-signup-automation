$samples = @()
for ($i = 0; $i -lt 6; $i++) {
    $c = Get-Counter '\Network Interface(*)\Bytes Total/sec' -ErrorAction SilentlyContinue
    $sum = 0
    foreach ($s in $c.CounterSamples) {
        if ($s.InstanceName -match 'isatap|Loopback|Teredo|Pseudo') { continue }
        $sum += $s.CookedValue
    }
    $samples += $sum
    Start-Sleep -Seconds 2
}
$avg = ($samples | Measure-Object -Average).Average
$peak = ($samples | Measure-Object -Maximum).Maximum
"avg_mbps=" + [math]::Round($avg * 8 / 1MB, 2)
"peak_mbps=" + [math]::Round($peak * 8 / 1MB, 2)
"avg_mb_per_min=" + [math]::Round($avg * 60 / 1MB, 1)
"projected_gb_per_day=" + [math]::Round($avg * 86400 / 1GB, 1)
