$ErrorActionPreference = 'SilentlyContinue'
"tcp_443_to_roblox_edge=" + (Test-NetConnection -ComputerName '128.116.54.3' -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue)
"tcp_443_to_google=" + (Test-NetConnection -ComputerName '8.8.8.8' -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue)
"tcp_443_to_cloudflare=" + (Test-NetConnection -ComputerName '1.1.1.1' -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue)
& cmd.exe /c 'curl.exe -4 -sS -o NUL -w "code=%{http_code} time=%{time_total}\n" --max-time 30 https://www.roblox.com/ 2>&1'
& cmd.exe /c 'curl.exe -4 -sS -o NUL -w "code=%{http_code}\n" --max-time 30 https://www.google.com/ 2>&1'
