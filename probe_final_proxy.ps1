$ErrorActionPreference = 'SilentlyContinue'
$lines = @(Get-Content 'C:\px-signup\proxy.txt' | Where-Object { $_.Trim() -ne '' })
"lines=" + $lines.Count
"new_cred_lines=" + (@($lines | Where-Object { $_ -match 'narernmnw' }).Count)
"old_cred_lines=" + (@($lines | Where-Object { $_ -match 'narersaahx' }).Count)
"first_line_user=" + ([regex]::Match($lines[0], '://([^:]+):').Groups[1].Value -replace '\d{4,}', 'N')
"--- live curl through line 1 ---"
$r = & curl.exe -s --noproxy '' -x $lines[0] --max-time 20 'http://ip-api.com/json/?fields=query,country,as' 2>$null
"  $r"
"--- same line, second call (session pin check) ---"
$r2 = & curl.exe -s --noproxy '' -x $lines[0] --max-time 20 'http://ip-api.com/json/?fields=query' 2>$null
"  $r2"
