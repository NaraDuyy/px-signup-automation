# What is actually inside the 'other' bucket?
# Every failed attempt keeps its driver log in failures\<ts>_<kind>_w<slot>.log,
# so the classification can be checked against the last lines of the attempt.
$ErrorActionPreference = "SilentlyContinue"
$dir = 'C:\px-signup\failures'
$files = Get-ChildItem $dir -Filter '*_other_w*.log' | Sort-Object LastWriteTime -Descending |
         Select-Object -First 60
"other logs examined: $($files.Count)  (newest $($files[0].LastWriteTime.ToString('HH:mm:ss')) - oldest $($files[-1].LastWriteTime.ToString('HH:mm:ss')))"

$groups = @{}
foreach ($f in $files) {
    $lines = Get-Content $f.FullName | Where-Object { $_.Trim() -ne '' }
    $tail = ($lines | Select-Object -Last 3) -join ' | '
    # normalise: drop clock times, durations, ids, numbers
    $k = $tail -replace '\d{2}:\d{2}:\d{2}', 'T' -replace '\d+\.\d+s?', 'N' `
                -replace '\d+', 'N' -replace '\s+', ' '
    if ($k.Length -gt 110) { $k = $k.Substring(0, 110) }
    if (-not $groups.ContainsKey($k)) { $groups[$k] = 0 }
    $groups[$k]++
}
"--- distinct tails: $($groups.Count)"
$groups.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 |
    ForEach-Object { "{0,3}x  {1}" -f $_.Value, $_.Key }
