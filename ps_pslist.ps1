$out = 'C:\px-signup\pslist.txt'
$lines = @()
$all = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'")
$lines += "powershell_count=" + $all.Count
foreach ($p in $all) {
    $cl = $p.CommandLine
    if ($cl -match 'ps_') {
        $lines += ("pid=" + $p.ProcessId + " " + $cl)
    }
}
$lines += "roblox=" + @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue).Count
$lines | Out-File $out -Encoding ascii
