$out = 'C:\px-signup\cleanup.txt'
$lines = @()
# 1) revert hosts changes
$h = 'C:\Windows\System32\drivers\etc\hosts'
$bak = 'C:\px-signup\hosts.bak'
if (Test-Path $bak) {
    Copy-Item $bak $h -Force
    $lines += "hosts_reverted"
} else { $lines += "hosts_bak_missing" }
& ipconfig /flushdns | Out-Null
$lines += "hosts_tail:"
$lines += (Get-Content $h -Tail 4)
# 2) restart the fleet on this host
$bat = 'C:\px-signup\cdp_loop_tpl10b.bat'
$lines += "bat_exists=" + (Test-Path $bat)
if (Test-Path $bat) {
    Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = ('cmd.exe /c "' + $bat + '"') } | Out-Null
    $lines += "fleet_started"
}
Start-Sleep -Seconds 25
$lines += "wv2=" + @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue).Count
$lines += "py=" + @(Get-Process python -ErrorAction SilentlyContinue).Count
$lines += "roblox=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$lines | Out-File $out -Encoding ascii
