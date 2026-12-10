$ErrorActionPreference = 'SilentlyContinue'
$t = Get-Content 'C:\px-signup\cdp_live.log' -Tail 3000
"traceback=" + (($t | Select-String -SimpleMatch 'Traceback').Count)
"--- matches ---"
($t | Select-String -Pattern 'Traceback|Exception|NameError|AttributeError|TypeError|not defined' |
    Select-Object -Last 15 | ForEach-Object { $_.Line })
"--- last 30 ---"
Get-Content 'C:\px-signup\cdp_live.log' -Tail 30
"--- host log tail ---"
Get-Content 'C:\px-signup\webview2_host.log' -Tail 12
