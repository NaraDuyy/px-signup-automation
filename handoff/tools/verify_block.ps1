$ErrorActionPreference = 'SilentlyContinue'
foreach ($p in 3389, 445, 135, 5900, 5985, 902) {
    "  $p = " + (Test-NetConnection -ComputerName '100.90.163.120' -Port $p -InformationLevel Quiet -WarningAction SilentlyContinue)
}
