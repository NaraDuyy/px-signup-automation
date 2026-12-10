$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\scale.txt'
$lines = @()
$c1 = @(Get-CimInstance Win32_Processor | ForEach-Object { $_.LoadPercentage })
$lines += "cpu_a=" + ($c1 | Measure-Object -Sum).Sum
Start-Sleep -Seconds 3
$c2 = @(Get-CimInstance Win32_Processor | ForEach-Object { $_.LoadPercentage })
$lines += "cpu_b=" + ($c2 | Measure-Object -Sum).Sum
Start-Sleep -Seconds 3
$c3 = @(Get-CimInstance Win32_Processor | ForEach-Object { $_.LoadPercentage })
$lines += "cpu_c=" + ($c3 | Measure-Object -Sum).Sum
$lines += "threads=" + (Get-CimInstance Win32_ComputerSystem).NumberOfLogicalProcessors
$lines += "wv2_procs=" + @(Get-Process msedgewebview2).Count
$lines += "py_procs=" + @(Get-Process python).Count
$os = Get-CimInstance Win32_OperatingSystem
$lines += "mem_free_gb=" + [Math]::Round($os.FreePhysicalMemory / 1MB, 1) + "/" + [Math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
$lines += "launchers=" + @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'run_cdp_live' }).Count
$lines += "hosts=" + @(Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'webview2_host' }).Count
$lines | Out-File $out -Encoding ascii
