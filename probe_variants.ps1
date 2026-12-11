$ErrorActionPreference = 'SilentlyContinue'
$hp = 'na-dc.vaultproxies.com:10808'
$u = 'narernmnw1'
$pw = '2wwhvgcgzo'
$s1 = [guid]::NewGuid().ToString('N').Substring(0,8)
$s2 = [guid]::NewGuid().ToString('N').Substring(0,8)
$s3 = [guid]::NewGuid().ToString('N').Substring(0,8)
$variants = @(
  @{ n = 'plain';            u = "$u" },
  @{ n = 'sess-life';        u = "$u-sess-$s1-life-600" },
  @{ n = 'geo-us-sess-life'; u = "$u-geo-us-sess-$s2-life-600" },
  @{ n = 'session';          u = "$u-session-$s3" }
)
foreach ($v in $variants) {
  $px = "http://$($v.u):$($pw)@$hp"
  $out = & curl.exe -s --max-time 20 -x $px 'http://ip-api.com/json/?fields=query,country,as' 2>&1
  "variant=" + $v.n + "  -> " + ($out -join ' ')
}
