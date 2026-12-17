$out = 'C:\px-signup\status20.txt'
('status ' + (Get-Date -Format 'HH:mm:ss')) | Out-File $out -Encoding ascii
$nc = Get-Item 'C:\px-signup\new_cookies.txt'
('new_cookies.txt ' + $nc.Length + ' bytes mtime ' + $nc.LastWriteTime.ToString('HH:mm:ss')) | Out-File $out -Append -Encoding ascii
$cl = Get-ChildItem 'C:\px-signup\claims' -Filter *.claim -ErrorAction SilentlyContinue
('claims: ' + @($cl).Count) | Out-File $out -Append -Encoding ascii
$cl | Sort-Object LastWriteTime -Descending | Select-Object -First 8 | ForEach-Object { ($_.Name + ' ' + $_.LastWriteTime.ToString('HH:mm:ss') + ' ' + $_.Length) | Out-File $out -Append -Encoding ascii }
'--- w9 tail' | Out-File $out -Append -Encoding ascii
Get-Content 'C:\px-signup\autojoin_w9.log' -Tail 2 -ErrorAction SilentlyContinue | ForEach-Object { $_.Substring(0, [Math]::Min(160, $_.Length)) | Out-File $out -Append -Encoding ascii }
'--- w11 tail' | Out-File $out -Append -Encoding ascii
Get-Content 'C:\px-signup\autojoin_w11.log' -Tail 3 -ErrorAction SilentlyContinue | ForEach-Object { $_.Substring(0, [Math]::Min(160, $_.Length)) | Out-File $out -Append -Encoding ascii }
'--- w13 tail' | Out-File $out -Append -Encoding ascii
Get-Content 'C:\px-signup\autojoin_w13.log' -Tail 2 -ErrorAction SilentlyContinue | ForEach-Object { $_.Substring(0, [Math]::Min(160, $_.Length)) | Out-File $out -Append -Encoding ascii }
