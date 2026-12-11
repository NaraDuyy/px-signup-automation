$ErrorActionPreference = 'SilentlyContinue'
$lines = @(Get-Content 'C:\px-signup\proxy.txt' | Where-Object { $_.Trim() -ne '' })
"lines=" + $lines.Count
$first = $lines[0].Trim()
"line_len=" + $first.Length
$out = & curl.exe -s --max-time 20 -x $first 'http://ip-api.com/json/?fields=query,country,as' 2>&1
"line1_exit=" + ($out -join ' ')
$mid = $lines[[int]($lines.Count / 2)].Trim()
$out2 = & curl.exe -s --max-time 20 -x $mid 'http://ip-api.com/json/?fields=query,country' 2>&1
"line_mid_exit=" + ($out2 -join ' ')
$last = $lines[-1].Trim()
$out3 = & curl.exe -s --max-time 20 -x $last 'http://ip-api.com/json/?fields=query,country' 2>&1
"line_last_exit=" + ($out3 -join ' ')
