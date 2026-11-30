# Print every spooled account line, then delete the file it came from.
# Only files at least 8 seconds old are touched: a file the driver is still
# writing reads as empty, and deleting it there loses the account outright.
$sp = "C:\px-signup\out"
$cut = (Get-Date).AddSeconds(-8)
Get-ChildItem $sp -Filter "*.txt" -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -lt $cut } |
    Sort-Object LastWriteTime |
    ForEach-Object {
        $c = Get-Content $_.FullName -ErrorAction SilentlyContinue
        if ($c) {
            $c
            Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue
        }
    }
