$exe = Join-Path $env:LOCALAPPDATA "Roblox\Versions\version-2c6fd5e09aaf4cfa\RobloxPlayerBeta.exe"
$link = (Get-Content "C:\px-signup\join_link.txt" -Raw).Trim()
"exe_exists=" + (Test-Path $exe) + " link_len=" + $link.Length
$out = "C:\px-signup\launch_out.txt"
try {
  $p = Start-Process -FilePath $exe -ArgumentList $link -PassThru -ErrorAction Stop
  "started_pid=" + $p.Id | Out-File $out -Encoding ascii
} catch {
  "start_failed=" + $_.Exception.Message | Out-File $out -Encoding ascii
  exit 1
}
Start-Sleep -Seconds 20
$procs = @(Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue)
"procs_after_20s=" + $procs.Count | Out-File $out -Append -Encoding ascii
$logdir = "$env:LOCALAPPDATA\Roblox\logs"
if (Test-Path $logdir) {
  $latest = Get-ChildItem $logdir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  "log=" + $latest.Name | Out-File $out -Append -Encoding ascii
  Get-Content $latest.FullName -Tail 6 | Out-File $out -Append -Encoding ascii
}
