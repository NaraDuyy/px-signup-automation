ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -i ~/.ssh/dedicated_ed25519 ADMIN@100.78.45.10 'powershell -NoProfile -Command "
Get-ChildItem C:\px-signup\proxy*.txt | ForEach-Object { Write-Output ($_.Name + \" mtime=\" + $_.LastWriteTime.ToString(\"MM-dd HH:mm\") + \" lines=\" + (Get-Content $_.FullName | Measure-Object -Line).Lines) }
Write-Output \"--- proxy.txt first 2:\"
Get-Content C:\px-signup\proxy.txt -TotalCount 2
Write-Output \"--- distinct /16 in pool:\"
(Get-Content C:\px-signup\proxy.txt | ForEach-Object { ($_ -split \":\")[0] } | ForEach-Object { ($_ -split \"\.\")[0..1] -join \".\" } | Group-Object | Sort-Object Count -Descending | Select-Object -First 6 | ForEach-Object { $_.Name + \" x\" + $_.Count })
Write-Output \"--- cdp_live.log:\"
$l = Get-Item C:\px-signup\cdp_live.log -EA 0; if ($l) { Write-Output ($l.LastWriteTime.ToString(\"MM-dd HH:mm\") + \" size=\" + $l.Length) }
"' 2>/dev/null | tr -d '\r' | grep -av "post-quantum\|openssh\|store"
