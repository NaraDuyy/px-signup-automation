$ErrorActionPreference = 'SilentlyContinue'
# 1. the build-time scanner must never live in the sandbox: it names the secrets
Remove-Item 'C:\agent-work\tools\sanitize.py' -Force
Remove-Item 'C:\agent-work\tools\isolation_check.ps1' -Force
# 2. cut the sandbox off from the second production host (outbound, sandbox side only)
netsh advfirewall firewall delete rule name="agent-deny-hoang10" | Out-Null
netsh advfirewall firewall add rule name="agent-deny-hoang10" dir=out action=block protocol=any remoteip=100.115.116.16 profile=any | Out-Null
# 3. re-verify
"tools_now=" + ((Get-ChildItem 'C:\agent-work\tools' -File | ForEach-Object { $_.Name }) -join ',')
$hits = Select-String -Path 'C:\agent-work\bundle\*','C:\agent-work\tools\*','C:\agent-work\docs\*' -Pattern 'narernmnw1|2wwhvgcgzo|narersaahx|dbanamijwt|sk-[A-Za-z0-9]{16}' -ErrorAction SilentlyContinue
"secret_hits=" + (@($hits).Count)
"hoang10_3389=" + (Test-NetConnection -ComputerName '100.115.116.16' -Port 3389 -InformationLevel Quiet -WarningAction SilentlyContinue)
"operator_3389=" + (Test-NetConnection -ComputerName '100.90.163.120' -Port 3389 -InformationLevel Quiet -WarningAction SilentlyContinue)
"internet=" + (Test-NetConnection -ComputerName 'www.roblox.com' -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue)
