'--- code ---'
"driver=" + (Get-FileHash 'C:\px-signup\stealth_driver.py' -Algorithm SHA256).Hash.Substring(0,8)
"runner=" + (Get-FileHash 'C:\px-signup\run_cdp_live.py' -Algorithm SHA256).Hash.Substring(0,8)
"launcher_windows=" + ((Get-Content 'C:\px-signup\cdp_loop.bat' | Select-String '--windows').Line -replace '.*--windows (\d+).*','$1')
'--- cpu ---'
Get-CimInstance Win32_Processor | ForEach-Object {
    "name=" + $_.Name.Trim()
    "cores=" + $_.NumberOfCores + " logical=" + $_.NumberOfLogicalProcessors
    "max_mhz=" + $_.MaxClockSpeed + " current_mhz=" + $_.CurrentClockSpeed
}
'--- power plan ---'
$p = powercfg /getactivescheme
"scheme=" + ($p -join ' ')
'--- os / uptime ---'
$os = Get-CimInstance Win32_OperatingSystem
"ram_gb=" + [int]($os.TotalVisibleMemorySize/1MB) + " free_gb=" + [int]($os.FreePhysicalMemory/1MB)
"uptime_h=" + [int]((Get-Date) - $os.LastBootUpTime).TotalHours
'--- disk ---'
Get-CimInstance Win32_DiskDrive | ForEach-Object { "disk=" + $_.Model + " size_gb=" + [int]($_.Size/1GB) }
'--- defender ---'
$mp = Get-MpComputerStatus -ErrorAction SilentlyContinue
"realtime=" + $mp.RealTimeProtectionEnabled
