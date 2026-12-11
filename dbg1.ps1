$out = & powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\run_batch4.ps1 -Adb 127.0.0.1:5559 -Port 18080 -Sess r1 -Count 1 -Rotate -Idx 2 2>&1
"rc_batch=" + $LASTEXITCODE
($out -join "`n")
