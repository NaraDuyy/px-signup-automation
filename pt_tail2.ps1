'--- idx2 (14) ---'
Get-Content 'C:\px-signup\pt20_2.out' -Tail 14
'--- idx3 (14) ---'
Get-Content 'C:\px-signup\pt20_3.out' -Tail 14
'fails=' + (((Get-ChildItem 'C:\px-signup\shots\ldz*_FAIL.png' -ErrorAction SilentlyContinue) | Sort-Object LastWriteTime | Select-Object -Last 3 | ForEach-Object { $_.Name + ' ' + $_.Length }) -join ' ; ')
