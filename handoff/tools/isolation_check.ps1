$ErrorActionPreference = 'SilentlyContinue'
$target = '100.90.163.120'
"--- reachability from sandbox to operator machine ---"
foreach ($p in 135, 139, 445, 3389, 5985, 5986) {
    $r = Test-NetConnection -ComputerName $target -Port $p -InformationLevel Quiet -WarningAction SilentlyContinue
    "  port $p reachable=" + $r
}
"--- ping ---"
"  ping_succeeded=" + (Test-Connection -ComputerName $target -Count 1 -Quiet -ErrorAction SilentlyContinue)
"--- secret scan of the deployed bundle ---"
$hits = Select-String -Path 'C:\agent-work\bundle\*','C:\agent-work\tools\*','C:\agent-work\docs\*' -Pattern 'narernmnw1|2wwhvgcgzo|narersaahx|dbanamijwt|sk-[A-Za-z0-9]{16}' -ErrorAction SilentlyContinue
"  secret_hits=" + (@($hits).Count)
$hits | Select-Object -First 5 | ForEach-Object { "    " + $_.Filename + ":" + $_.LineNumber }
"--- does the sandbox hold our key or a route to hoang10? ---"
"  ssh_dir_files=" + (@(Get-ChildItem 'C:\Users\ADMIN\.ssh' -File -ErrorAction SilentlyContinue).Count)
"  hoang10_reachable_3389=" + (Test-NetConnection -ComputerName '100.115.116.16' -Port 3389 -InformationLevel Quiet -WarningAction SilentlyContinue)
