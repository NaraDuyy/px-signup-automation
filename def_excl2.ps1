$ErrorActionPreference = "SilentlyContinue"
$paths = @("C:\px-signup", "C:\Users\Duy\AppData\Local\Temp")
Add-MpPreference -ExclusionPath $paths
Add-MpPreference -ExclusionProcess @("python.exe","msedgewebview2.exe","msedge.exe")
$p = Get-MpPreference
"excl_paths: " + (($p.ExclusionPath) -join ";")
