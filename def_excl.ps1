$ErrorActionPreference = "SilentlyContinue"
$tmp = "$env:LOCALAPPDATA\Temp"
$paths = @("C:\px-signup", $tmp)
$procs = @("python.exe", "msedgewebview2.exe", "msedge.exe")
Add-MpPreference -ExclusionPath $paths
Add-MpPreference -ExclusionProcess $procs
$p = Get-MpPreference
"excl_paths: " + (($p.ExclusionPath) -join ";")
"excl_procs: " + (($p.ExclusionProcess) -join ";")
