$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\old513.txt'
$lines = @()
# stop whatever is running now
$py = @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'run_cdp_live' })
$lines += "py_stop=" + $py.Count
foreach ($x in $py) { Stop-Process -Id $x.ProcessId -Force }
$cm = @(Get-CimInstance Win32_Process -Filter "Name='cmd.exe'" | Where-Object { $_.CommandLine -match 'cdp_loop' })
$lines += "cmd_stop=" + $cm.Count
foreach ($x in $cm) { Stop-Process -Id $x.ProcessId -Force }
Start-Sleep -Seconds 2
$w = @(Get-Process msedgewebview2 -ErrorAction SilentlyContinue)
$lines += "wv_stop=" + $w.Count
$w | Stop-Process -Force
Start-Sleep -Seconds 6
# unpack the old tree next to the live one (separate jsonl/proxy paths)
Remove-Item -Recurse -Force C:\px-signup\old51378c
New-Item -ItemType Directory -Force -Path C:\px-signup\old51378c | Out-Null
& tar.exe -xf C:\px-signup\e513.tgz -C C:\px-signup\old51378c
Copy-Item C:\px-signup\proxy.txt C:\px-signup\old51378c\proxy.txt -Force
$lines += "files=" + @(Get-ChildItem C:\px-signup\old51378c -File).Count
$lines += "has_run=" + (Test-Path C:\px-signup\old51378c\run_cdp_live.py)
$lines += "proxy_lines=" + @(Get-Content C:\px-signup\old51378c\proxy.txt | Where-Object { $_.Trim().Length -gt 10 }).Count
$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{ CommandLine = 'cmd.exe /c C:\px-signup\old51378c\old513.bat' }
$lines += "wmi_rc=" + $r.ReturnValue + " pid=" + $r.ProcessId
$lines | Out-File $out -Encoding ascii
