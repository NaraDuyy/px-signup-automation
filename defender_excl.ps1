# Defender exclusions for the fleet's hot paths and process images.
$ErrorActionPreference = "Continue"
$paths = @("C:\px-signup", "$env:LOCALAPPDATA\Temp", "C:\Program Files (x86)\Microsoft\EdgeWebView")
$procs = @("python.exe", "msedgewebview2.exe", "msedge.exe", "wscript.exe")

foreach ($p in $paths) {
    try { Add-MpPreference -ExclusionPath $p -ErrorAction Stop; "path ok: $p" }
    catch { "path FAIL: $p -> $($_.Exception.Message)" }
}
foreach ($p in $procs) {
    try { Add-MpPreference -ExclusionProcess $p -ErrorAction Stop; "proc ok: $p" }
    catch { "proc FAIL: $p -> $($_.Exception.Message)" }
}

$mp = Get-MpPreference
"--- resulting paths: " + ($mp.ExclusionPath -join ";")
"--- resulting procs: " + ($mp.ExclusionProcess -join ";")
try { "--- rtp: " + (Get-MpComputerStatus).RealTimeProtectionEnabled } catch { "rtp query failed: $($_.Exception.Message)" }
try { "--- tamper: " + (Get-MpComputerStatus).IsTamperProtected } catch { }
try { "--- av_enabled: " + (Get-MpComputerStatus).AntivirusEnabled } catch { }
