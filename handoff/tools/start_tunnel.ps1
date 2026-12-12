$ErrorActionPreference = 'SilentlyContinue'
# Start a reverse TCP tunnel hoang9:22 -> public relay, and record the address.
$log  = 'C:\agent-work\tunnel.log'
$err  = 'C:\agent-work\tunnel.err'
Remove-Item $log, $err -Force -ErrorAction SilentlyContinue

$args = @(
  '-o','StrictHostKeyChecking=accept-new',
  '-o','ServerAliveInterval=20',
  '-o','ServerAliveCountMax=3',
  '-o','ExitOnForwardFailure=yes',
  '-p','443',
  '-R0:localhost:22',
  'tcp@a.pinggy.io'
)
$p = Start-Process -FilePath 'C:\Windows\System32\OpenSSH\ssh.exe' -ArgumentList $args `
      -RedirectStandardOutput $log -RedirectStandardError $err -WindowStyle Hidden -PassThru
"pid=" + $p.Id
Start-Sleep -Seconds 18
"--- stdout ---"
Get-Content $log -ErrorAction SilentlyContinue
"--- stderr ---"
Get-Content $err -ErrorAction SilentlyContinue
