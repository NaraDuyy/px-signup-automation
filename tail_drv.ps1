$f = Get-ChildItem 'C:\px-signup\live_*_drv.log' -ErrorAction SilentlyContinue |
     Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($f) {
    "file=" + $f.Name + "  age_s=" + [int]((Get-Date) - $f.LastWriteTime).TotalSeconds
    "--- tail:"
    Get-Content $f.FullName -Tail 25
} else { "no drv logs" }
