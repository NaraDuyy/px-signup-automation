$out = 'C:\px-signup\fwd2state.txt'
$lines = @()
# kill any running forwarder
$procs = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'")
$killed = 0
foreach ($p in $procs) {
    if ($p.CommandLine -and ($p.CommandLine -like '*proxy_fwd*')) {
        Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
        $killed++
    }
}
$lines += "killed=$killed"
Start-Sleep -Seconds 2
$py = 'C:\Program Files\Python313\python.exe'
if (-not (Test-Path $py)) { $py = 'python.exe' }
$cmd = 'cmd.exe /c ""' + $py + '" C:\px-signup\proxy_fwd2.py > C:\px-signup\fwd2.log 2>&1"'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd } | Out-Null
$ok = ''
for ($i = 0; $i -lt 12; $i++) {
    Start-Sleep -Seconds 5
    $ok = (& curl.exe -s -o NUL -w '%{http_code}' --max-time 12 -x http://127.0.0.1:8888 https://www.roblox.com/) 2>$null
    if ($ok -eq '200') { break }
}
$lines += "fwd_code=$ok"
$lines += "--- fwd2.log ---"
if (Test-Path 'C:\px-signup\fwd2.log') {
    $lines += (Get-Content 'C:\px-signup\fwd2.log' -Tail 12)
}
$lines | Out-File $out -Encoding ascii
