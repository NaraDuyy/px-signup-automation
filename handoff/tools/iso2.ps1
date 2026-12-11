$ErrorActionPreference = 'SilentlyContinue'
$t = '100.90.163.120'
"--- sandbox -> operator machine (expect all False) ---"
foreach ($p in 3389, 445, 135, 5900, 5905, 902, 8791, 5985) {
    "  $p = " + (Test-NetConnection -ComputerName $t -Port $p -InformationLevel Quiet -WarningAction SilentlyContinue)
}
"--- sandbox -> hoang10 (policy says never; not firewalled on this host) ---"
"  3389 = " + (Test-NetConnection -ComputerName '100.115.116.16' -Port 3389 -InformationLevel Quiet -WarningAction SilentlyContinue)
"--- sandbox -> product (must work) ---"
"  roblox_443 = " + (Test-NetConnection -ComputerName 'www.roblox.com' -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue)
