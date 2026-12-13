$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\relay_keeper.log'
for ($s = 1; $s -le 5; $s++) {
    $port = 18080 + $s
    $ip = (& C:\Windows\System32\curl.exe -s --max-time 8 -x ("http://127.0.0.1:" + $port) https://api.ipify.org) -join ''
    if (-not $ip) {
        foreach ($p in (Get-CimInstance Win32_Process -Filter "Name='python.exe'")) {
            if ($p.CommandLine -match 'relay_aw' -and $p.CommandLine -match ("--port\s+" + $port)) {
                Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
            }
        }
        Start-Sleep -Seconds 1
        Start-Process -FilePath 'C:\Program Files\Python313\python.exe' -ArgumentList 'C:\px-signup\relay_aw.py', '--port', $port, '--line', $s, '--up', 'eu-1.nettify.xyz:8080', '--session', ('k' + $s + (Get-Random -Maximum 99)) -WindowStyle Hidden | Out-Null
        Start-Sleep -Seconds 5
        $ip = (& C:\Windows\System32\curl.exe -s --max-time 12 -x ("http://127.0.0.1:" + $port) https://api.ipify.org) -join ''
        Add-Content $out ((Get-Date -Format 'HH:mm:ss') + " restart p$port ip=$ip")
    }
}
