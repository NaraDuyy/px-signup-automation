$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\bring.txt'
"started $(Get-Date -Format HH:mm:ss)" | Out-File $out -Encoding ascii
$lines = @()
try {
    $listen = @(Get-NetTCPConnection -LocalPort 8888 -State Listen -ErrorAction SilentlyContinue).Count
    $lines += "listen_before=" + $listen
    $code = (& curl.exe -s -o NUL -w '%{http_code}' --max-time 15 -x http://127.0.0.1:8888 https://www.roblox.com/) 2>$null
    $lines += "fwd_code_before=" + $code
    $lines | Out-File $out -Encoding ascii -Append
    if ($listen -eq 0 -or $code -ne '200') {
        $fw = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'proxy_fwd' })
        foreach ($x in $fw) { Stop-Process -Id $x.ProcessId -Force }
        Start-Sleep -Seconds 2
        $r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd.exe /c ""C:\Program Files\Python313\python.exe" C:\px-signup\proxy_fwd.py > C:\px-signup\fwd.log 2>&1"' }
        Start-Sleep -Seconds 6
        $code = (& curl.exe -s -o NUL -w '%{http_code}' --max-time 15 -x http://127.0.0.1:8888 https://www.roblox.com/) 2>$null
        $lines += "fwd_restarted rc=" + $r.ReturnValue + " code=" + $code
        $lines | Out-File $out -Encoding ascii -Append
    }
    Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 6
    $env:HTTP_PROXY = 'http://127.0.0.1:8888'
    $env:HTTPS_PROXY = 'http://127.0.0.1:8888'
    $env:http_proxy = 'http://127.0.0.1:8888'
    $env:https_proxy = 'http://127.0.0.1:8888'
    $exe = Join-Path $env:LOCALAPPDATA 'Roblox\Versions\version-2366ba214ec740ca\RobloxPlayerBeta.exe'
    $p = Start-Process -FilePath $exe -PassThru
    $lines += "player_pid=" + $p.Id
    $lines | Out-File $out -Encoding ascii -Append
    Start-Sleep -Seconds 50
    $lines += "alive=" + [bool](Get-Process -Id $p.Id -ErrorAction SilentlyContinue)
    $f = Get-ChildItem $env:LOCALAPPDATA\Roblox\logs\*.log | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    $t = Get-Content $f.FullName -Tail 900
    $lines += "log=" + $f.Name
    $lines += "flags_ok=" + @($t | Select-String -Pattern 'Successfully loaded flags').Count
    $lines += "connectfail=" + @($t | Select-String -Pattern 'NetFail|ConnectFail').Count
    $lines += "http200=" + @($t | Select-String -Pattern 'status:200').Count
} catch {
    $lines += "ERR=" + $_.Exception.Message
}
$lines | Out-File $out -Encoding ascii -Append
