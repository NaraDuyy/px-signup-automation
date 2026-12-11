$ErrorActionPreference = 'SilentlyContinue'
"--- webview2_host.log tail 25 ---"
Get-Content 'C:\px-signup\webview2_host.log' -Tail 25
"--- cdp_live.log mtime ---"
(Get-Item 'C:\px-signup\cdp_live.log').LastWriteTime.ToString('MM-dd HH:mm:ss') + "  size=" + (Get-Item 'C:\px-signup\cdp_live.log').Length
"--- cdp_live.log tail 8 ---"
Get-Content 'C:\px-signup\cdp_live.log' -Tail 8
"--- jsonl mtime ---"
(Get-Item 'C:\px-signup\cdp_live.jsonl').LastWriteTime.ToString('MM-dd HH:mm:ss')
