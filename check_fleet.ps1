"python=" + @(Get-Process python -EA SilentlyContinue).Count
"edge=" + @(Get-Process msedgewebview2 -EA SilentlyContinue).Count
"live_runs=" + @(Get-Content C:\px-signup\cdp_live.jsonl -EA SilentlyContinue).Count
"created=" + @(Get-Content C:\px-signup\created.txt -EA SilentlyContinue).Count
"proxy=" + @(Get-Content C:\px-signup\proxy.txt -EA SilentlyContinue).Count
