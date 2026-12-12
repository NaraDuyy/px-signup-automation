$ErrorActionPreference = 'SilentlyContinue'
"--- NICs ---"
Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike '127.*' } |
  ForEach-Object { "  " + $_.IPAddress + "/" + $_.PrefixLength + "  if=" + $_.InterfaceAlias }
"--- default route ---"
Get-NetRoute -DestinationPrefix '0.0.0.0/0' | ForEach-Object { "  gw=" + $_.NextHop + " if=" + $_.InterfaceAlias }
"--- public egress (direct) ---"
$ip = & curl.exe -s --noproxy '*' --max-time 12 https://api.ipify.org 2>$null
"  public_ip=$ip"
"--- sshd config (effective) ---"
& 'C:\Windows\System32\OpenSSH\sshd.exe' -T 2>$null | Select-String '^(port|listenaddress|passwordauthentication|pubkeyauthentication|permitrootlogin|authorizedkeysfile|allowusers|match)'
"--- sshd service + firewall ---"
"  sshd_service=" + (Get-Service sshd -ErrorAction SilentlyContinue).Status
Get-NetFirewallRule -DisplayName '*SSH*' -ErrorAction SilentlyContinue |
  ForEach-Object { "  rule: " + $_.DisplayName + " dir=" + $_.Direction + " action=" + $_.Action + " enabled=" + $_.Enabled }
"--- admin authorized keys ---"
$ak = 'C:\ProgramData\ssh\administrators_authorized_keys'
"  exists=" + (Test-Path $ak) + "  size=" + (Get-Item $ak -ErrorAction SilentlyContinue).Length
"  keys=" + (@(Get-Content $ak -ErrorAction SilentlyContinue | Where-Object { $_.Trim() }).Count)
