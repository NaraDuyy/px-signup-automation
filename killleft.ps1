$out = 'C:\px-signup\killleft.txt'
$all = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'"
$killed = 0
foreach ($p in $all) {
  if ($p.ProcessId -eq $PID) { continue }
  if ($p.CommandLine -match 'wintr\.ps1|winenv\.ps1|winprobe\.ps1|deskshot\.ps1|arrange20\.ps1') {
    ($p.ProcessId.ToString() + ' ' + $p.CommandLine.Substring(0, [Math]::Min(90, $p.CommandLine.Length))) | Out-File $out -Append -Encoding ascii
    try { Stop-Process -Id $p.ProcessId -Force -ErrorAction Stop; $killed++ } catch { }
  }
}
('killed ' + $killed) | Out-File $out -Append -Encoding ascii
