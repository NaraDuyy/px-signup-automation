$d = 'C:\Users\ADMIN\AppData\Local\Roblox\Versions\version-70bb79661b974de9'
foreach ($n in @('RobloxPlayerBeta.exe','WebView2Loader.dll','RobloxPlayerBeta.dll')) {
  $p = Join-Path $d $n
  if (Test-Path $p) {
    $b = [IO.File]::ReadAllBytes($p)
    $pe = [BitConverter]::ToInt32($b, 0x3c)
    $m = [BitConverter]::ToUInt16($b, $pe + 4)
    "{0} machine=0x{1:x}" -f $n, $m
  } else { "$n missing" }
}
