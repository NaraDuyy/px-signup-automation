# Are the profiles actually being rebuilt between attempts?
$root = Join-Path $env:TEMP ''
Get-ChildItem $root -Directory -Filter 'wv2_live_*' -ErrorAction SilentlyContinue |
  Sort-Object Name | ForEach-Object {
    $age = [int]((Get-Date) - $_.CreationTime).TotalSeconds
    "{0,-14} created {1}  age {2,5}s" -f $_.Name, $_.CreationTime.ToString('HH:mm:ss'), $age
  }
