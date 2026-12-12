$ErrorActionPreference = 'SilentlyContinue'
# Try each relay for 20s, print whatever address it announces.
$ssh = 'C:\Windows\System32\OpenSSH\ssh.exe'
$tests = @(
  @{ n = 'pinggy-a';  a = @('-p','443','-R0:localhost:22','a.pinggy.io') },
  @{ n = 'pinggy-tcp';a = @('-p','443','-R0:localhost:22','tcp@a.pinggy.io') },
  @{ n = 'serveo';    a = @('-R','0:localhost:22','serveo.net') }
)
foreach ($t in $tests) {
  $o = "C:\agent-work\t_$($t.n).out"
  $e = "C:\agent-work\t_$($t.n).err"
  Remove-Item $o, $e -Force -ErrorAction SilentlyContinue
  $base = @('-o','StrictHostKeyChecking=accept-new','-o','ServerAliveInterval=15','-o','ExitOnForwardFailure=yes','-o','ConnectTimeout=10')
  $p = Start-Process -FilePath $ssh -ArgumentList ($base + $t.a) -RedirectStandardOutput $o -RedirectStandardError $e -WindowStyle Hidden -PassThru
  Start-Sleep -Seconds 20
  "=== " + $t.n + " (pid " + $p.Id + " alive=" + (-not $p.HasExited) + ") ==="
  Get-Content $o -ErrorAction SilentlyContinue | ForEach-Object { "  out: $_" }
  Get-Content $e -ErrorAction SilentlyContinue | Where-Object { $_ -notmatch 'Pseudo-terminal' } | ForEach-Object { "  err: $_" }
  if ($p.HasExited) { "  exited code=" + $p.ExitCode }
}
