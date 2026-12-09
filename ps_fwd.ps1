$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\fwddata.txt'
$lines = @()
$cmdline = 'cmd.exe /c "C:\Program Files\Python313\python.exe" C:\px-signup\proxy_fwd.py > C:\px-signup\fwd.log 2>&1'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmdline }
$lines += "start_rc=" + $r.ReturnValue + " pid=" + $r.ProcessId
Start-Sleep -Seconds 6
$lines += "fwd_log=" + ((Get-Content C:\px-signup\fwd.log -ErrorAction SilentlyContinue) -join ' | ')
$l = @(Get-NetTCPConnection -LocalPort 8888 -State Listen -ErrorAction SilentlyContinue)
$lines += "listening_8888=" + $l.Count
$code = & curl.exe --max-time 20 -s -o NUL -w "%{http_code}" -x "http://127.0.0.1:8888" https://www.roblox.com/ 2>&1
$lines += "local_proxy_code=" + $code
$code2 = & curl.exe --max-time 20 -s -o NUL -w "%{http_code}" -x "http://127.0.0.1:8888" "https://clientsettingscdn.roblox.com/v2/client-version/WindowsPlayer" 2>&1
$lines += "cdn_code=" + $code2
$lines | Out-File $out -Encoding ascii
