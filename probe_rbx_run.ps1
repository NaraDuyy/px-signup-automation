"roblox_procs=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
if ($p) { "pid=" + $p.Id + " session=" + $p.SessionId + " cpu=" + [math]::Round($p.CPU,1) + " title='" + $p.MainWindowTitle + "'" }
"--- launcher task result ---"
(schtasks /query /tn px-launch-join /v /fo list | Select-String "Last Result") -join ""
