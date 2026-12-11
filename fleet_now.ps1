$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
"--- list2 ---"
& $ld list2
"--- vms dirs ---"
Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms' -Directory | Where-Object { $_.Name -like 'leidian*' } | ForEach-Object { $n = $_.Name; $v = Test-Path ("C:\LDPlayer\LDPlayer9\vms\$n\leidian.vbox"); "$n vbox=$v" }
"--- running ---"
"boxes=" + (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count
& 'C:\LDPlayer\LDPlayer9\adb.exe' devices
"--- hw ---"
"cpus=" + [Environment]::ProcessorCount
$os = Get-CimInstance Win32_OperatingSystem
"ram_gb=" + [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
"free_gb=" + [math]::Round($os.FreePhysicalMemory / 1MB, 1)
