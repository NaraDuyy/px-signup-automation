$slots = @(2,3,12,13,20,30,32,14,15,16,17,18,19,21,22,23,24,25,26,27)
$drv = 'C:\px-signup\ld_signup_os.ps1'
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*ld_signup_os*' } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Add-Content 'C:\px-signup\os_spawn.txt' ('--- run ' + (Get-Date -Format 'HH:mm:ss') + ' ---')
for ($k = 0; $k -lt $slots.Count; $k++) {
  $i = $slots[$k]
  $port = 18081 + $k
  $u = 'ldz' + (Get-Random -Minimum 1000000 -Maximum 9999999)
  $pw = 'Dk' + (Get-Random -Minimum 10000000 -Maximum 99999999) + 'zq'
  Add-Content 'C:\px-signup\ld_accounts_os.txt' ($u + ' ' + $pw)
  Remove-Item ("C:\px-signup\pt20_$i.out") -Force -ErrorAction SilentlyContinue
  $a = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$drv,'-U',$u,'-P',$pw,'-Idx',$i,'-ProxyPort',$port)
  Start-Process 'powershell.exe' -ArgumentList $a -WindowStyle Hidden -RedirectStandardOutput ("C:\px-signup\pw20_$i.out") -RedirectStandardError ("C:\px-signup\pw20_${i}_err.out")
  Add-Content 'C:\px-signup\os_spawn.txt' ("idx=$i port=$port user=$u")
  Start-Sleep -Seconds 8
}
