"---B1---"
Get-Content 'C:\px-signup\batch_18080.log' -Tail 2
"---B2---"
Get-Content 'C:\px-signup\batch_18081.log' -Tail 2
"---RUN---"
$n = (Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'run_batch4|ld_signup' } | Measure-Object).Count
"running=$n"
"---CNT---"
"ok=" + ((Select-String -Path 'C:\px-signup\batch_18080.log' -Pattern 'rc=0' | Measure-Object).Count + (Select-String -Path 'C:\px-signup\batch_18081.log' -Pattern 'rc=0' | Measure-Object).Count)
"cookies=" + ((Get-Content 'C:\px-signup\ld_cookies.txt' | Measure-Object).Count)
