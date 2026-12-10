$out = 'C:\px-signup\hosts.txt'
$lines = @()
$h = 'C:\Windows\System32\drivers\etc\hosts'
$bak = 'C:\px-signup\hosts.bak'
if (-not (Test-Path $bak)) { Copy-Item $h $bak -Force; $lines += "backup=created" } else { $lines += "backup=exists" }
$cur = Get-Content $h
$add = @(
  '127.0.0.1 silver.roblox.com',
  '127.0.0.1 lms-aws-us-east-1.roblox.com',
  '127.0.0.1 lms-aws-us-east-1-mia-2a.roblox.com',
  '127.0.0.1 lms-aws-ap-southeast-5.roblox.com',
  '127.0.0.1 lms-aws-ap-northeast-3.roblox.com',
  '127.0.0.1 voice.roblox.com'
)
$need = @()
foreach ($a in $add) {
    if (-not ($cur -contains $a)) { $need += $a }
}
if ($need.Count -gt 0) {
    Add-Content -Path $h -Value ($need -join "`r`n")
    $lines += "added=" + $need.Count
} else {
    $lines += "added=0"
}
& ipconfig /flushdns | Out-Null
$lines += "--- hosts tail ---"
$lines += (Get-Content $h -Tail 10)
$lines | Out-File $out -Encoding ascii
