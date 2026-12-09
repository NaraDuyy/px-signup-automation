$vdir = 'C:\Program Files\Roblox\Versions\version-36a2600cebf1487d'
"wv2_exes_in_app=" + @(Get-ChildItem $vdir -Recurse -Filter 'msedgewebview2.exe' -ErrorAction SilentlyContinue).Count
Get-ChildItem $vdir -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name
"---procs with webview in name---"
Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'webview' } |
    Group-Object ProcessName | ForEach-Object { "  " + $_.Name + " x" + $_.Count }
"---procs whose path is under Roblox---"
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object { $_.ExecutablePath -match 'Roblox' } |
    Select-Object -First 12 ProcessId, Name, @{n='path';e={$_.ExecutablePath}} |
    Format-Table -AutoSize | Out-String -Width 200
"---listening ports of player---"
$pids = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.ExecutablePath -match 'Roblox' } | Select-Object -ExpandProperty ProcessId)
Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue |
    Where-Object { $pids -contains $_.OwningProcess } |
    Select-Object LocalAddress, LocalPort, OwningProcess | Format-Table -AutoSize | Out-String -Width 100
