param([int]$Tabs = 3, [int]$PerTab = 1, [string]$Up = '', [int]$BootWaitMin = 12)
$cl = "powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\fleet.ps1 -Tabs $Tabs -PerTab $PerTab -BootWaitMin $BootWaitMin"
if ($Up -ne '') { $cl += " -Up $Up" }
$cmd = 'cmd.exe /c "' + $cl + ' >> C:\px-signup\fleet.out 2>&1"'
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = $cmd }
"fleet_spawn=$($r.ReturnValue)"
