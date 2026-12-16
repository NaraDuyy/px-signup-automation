$o='C:\px-signup\deploy_rot2.txt'
'go ' + (Get-Date -Format 'HH:mm:ss') | Out-File $o -Encoding ascii
Expand-Archive -Path 'C:\px-signup\vpn\vpnpool2.zip' -DestinationPath 'C:\px-signup\vpn\pool' -Force
Copy-Item 'C:\px-signup\vpn\manifest_combined.txt' 'C:\px-signup\vpn\pool\manifest.txt' -Force
('manifest lines: ' + (Get-Content 'C:\px-signup\vpn\pool\manifest.txt').Count) | Out-File $o -Append -Encoding ascii
('pool files: ' + (Get-ChildItem 'C:\px-signup\vpn\pool\*.ovpn').Count) | Out-File $o -Append -Encoding ascii
foreach ($p in '5555','5557','5561') {
  $j = Get-Content "C:\px-signup\vpn\rot_$p.json" -Raw | ConvertFrom-Json
  $j.idx = 0
  $j | ConvertTo-Json | Set-Content "C:\px-signup\vpn\rot_$p.json" -Encoding ascii
  ("rot_${p}: " + ((Get-Content "C:\px-signup\vpn\rot_$p.json" -Raw) -replace "`r`n",' ')) | Out-File $o -Append -Encoding ascii
}
'done' | Out-File $o -Append -Encoding ascii
