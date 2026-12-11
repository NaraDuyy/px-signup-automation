$j = Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian2.config' -Raw
"--- idx2 lines containing 720 ---"
($j -split '[,{}]') | Where-Object { $_ -match '720|1280|320|240|dpi|idth|eight' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' } | Select-Object -First 25
"--- idx20 same ---"
$j2 = Get-Content 'C:\LDPlayer\LDPlayer9\vms\config\leidian20.config' -Raw
($j2 -split '[,{}]') | Where-Object { $_ -match '720|1280|320|240|dpi|idth|eight' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' } | Select-Object -First 25
"--- raw head idx2 ---"
$j.Substring(0, [Math]::Min(900, $j.Length))
