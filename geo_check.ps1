# Where does this box egress, and how far is it from the proxy gateway?
try {
    $g = Invoke-RestMethod -Uri 'http://ip-api.com/json/?fields=status,country,city,isp,as,query' -TimeoutSec 15
    "public_ip=" + $g.query
    "geo=" + $g.country + " / " + $g.city
    "isp=" + $g.isp
    "as=" + $g.as
} catch {
    "geo_lookup_failed=" + $_.Exception.Message.Substring(0, [Math]::Min(80, $_.Exception.Message.Length))
}

# TCP connect time to the proxy gateway (no ICMP dependency)
$targets = @('na-dc.vaultproxies.com')
foreach ($t in $targets) {
    $times = @()
    for ($i = 0; $i -lt 5; $i++) {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        try {
            $c = New-Object Net.Sockets.TcpClient
            $iar = $c.BeginConnect($t, 10808, $null, $null)
            $ok = $iar.AsyncWaitHandle.WaitOne(5000)
            if ($ok) { $c.EndConnect($iar); $times += $sw.ElapsedMilliseconds }
            $c.Close()
        } catch { }
        Start-Sleep -Milliseconds 300
    }
    if ($times.Count -gt 0) {
        "tcp_connect_ms_min=" + ($times | Measure-Object -Minimum).Minimum +
        " avg=" + [int](($times | Measure-Object -Average).Average)
    } else {
        "tcp_connect=failed"
    }
}
