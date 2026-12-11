"--- scheduled tasks ---"
Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match 'px|ld|roblox|cycle|relay' } | ForEach-Object { "$($_.TaskName) state=$($_.State) path=$($_.TaskPath)" }
"--- task actions ---"
Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match 'px|ld|roblox|cycle|relay' } | ForEach-Object { $_.Actions | ForEach-Object { "  $($_.Execute) $($_.Arguments)" } }
"--- wscript/cscript ---"
Get-CimInstance Win32_Process -Filter "Name='wscript.exe' or Name='cscript.exe'" -ErrorAction SilentlyContinue | ForEach-Object { "pid=$($_.ProcessId) " + $_.CommandLine }
"--- trigger info ---"
Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match 'px|ld|roblox|cycle|relay' } | ForEach-Object { $_.Triggers | ForEach-Object { "  " + $_.CimClass.CimClassName + " repeat=" + $_.Repetition.Interval } }
