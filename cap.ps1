$d = Get-PSDrive C
"free_disk_gb=" + [math]::Round($d.Free / 1GB, 1)
$os = Get-CimInstance Win32_OperatingSystem
"free_ram_gb=" + [math]::Round($os.FreePhysicalMemory / 1MB, 1)
"vms_gb=" + [math]::Round((Get-ChildItem 'C:\LDPlayer\LDPlayer9\vms' -Directory | Where-Object { $_.Name -like 'leidian*' } | ForEach-Object { (Get-ChildItem $_.FullName -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum } | Measure-Object -Sum).Sum / 1GB, 1)
"boxes=" + (Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count
