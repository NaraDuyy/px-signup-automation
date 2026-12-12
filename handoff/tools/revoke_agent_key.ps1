$ErrorActionPreference = 'Stop'
$f = 'C:\ProgramData\ssh\administrators_authorized_keys'
Copy-Item $f "$f.bak" -Force
$keep = @(Get-Content $f | Where-Object { $_.Trim() -ne '' -and $_ -notmatch 'untrusted-agent-handoff' })
Set-Content -Path $f -Value $keep -Encoding ASCII
icacls $f /inheritance:r /grant 'Administrators:F' /grant 'SYSTEM:F' | Out-Null
Restart-Service sshd
Start-Sleep -Seconds 2
"sshd=" + (Get-Service sshd).Status
"keys_remaining=" + (@(Get-Content $f | Where-Object { $_.Trim() }).Count)
Get-Content $f | ForEach-Object { "  key: " + ($_ -split ' ')[-1] }
