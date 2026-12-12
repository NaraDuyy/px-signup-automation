$ErrorActionPreference = 'SilentlyContinue'
"bore_pub_7835=" + (Test-NetConnection -ComputerName 'bore.pub' -Port 7835 -InformationLevel Quiet -WarningAction SilentlyContinue)
"github_443   =" + (Test-NetConnection -ComputerName 'github.com' -Port 443   -InformationLevel Quiet -WarningAction SilentlyContinue)
"objects_443  =" + (Test-NetConnection -ComputerName 'objects.githubusercontent.com' -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue)
"router_80    =" + (Test-NetConnection -ComputerName '172.168.0.1' -Port 80  -InformationLevel Quiet -WarningAction SilentlyContinue)
"router_admin =" + (Test-NetConnection -ComputerName '172.168.0.1' -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue)
