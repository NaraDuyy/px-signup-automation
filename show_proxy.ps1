$p = 'C:\px-signup\proxy.txt'
if (Test-Path $p) {
    "lines=" + (Get-Content $p | Measure-Object -Line).Lines
    $first = Get-Content $p -First 1
    $masked = $first -replace '(?<=://)[^@]+@', '[CRED]@'
    "first=" + $masked
}
"--- refill scripts:"
Get-ChildItem 'C:\px-signup\refill*.bat' -ErrorAction SilentlyContinue | ForEach-Object { "  " + $_.Name + "  " + $_.Length + "B" }
"--- refill300.bat (credentials masked):"
if (Test-Path 'C:\px-signup\refill300.bat') {
    (Get-Content 'C:\px-signup\refill300.bat' -Raw) -replace '[A-Za-z0-9_\-]{16,}', '[MASKED]'
}
