Set-Content 'C:\px-signup\tabs.txt' -Value "2`r`n3`r`n12" -Encoding ASCII
netsh advfirewall firewall delete rule name="px_relays" 2>&1 | Out-Null
netsh advfirewall firewall add rule name="px_relays" dir=in action=allow protocol=TCP localport=18080-18120 2>&1 | Out-Null
$r = netsh advfirewall firewall show rule name="px_relays" | Select-String -Pattern 'LocalPort|Enabled'
($r | ForEach-Object { $_.Line.Trim() }) -join ' ; '
