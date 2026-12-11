$ErrorActionPreference = 'SilentlyContinue'
$ld = 'C:\LDPlayer\LDPlayer9'
"--- ldconsole usage ---"
$u = & "$ld\ldconsole.exe" 2>&1
"lines=" + ($u | Measure-Object).Count
($u | Select-String -Pattern 'proxy|Proxy|modify|installapp|adb' -SimpleMatch) | Select-Object -First 15 | ForEach-Object { "  " + $_.Line.Trim() }
"--- full head ---"
($u | Select-Object -First 30) | ForEach-Object { "  " + $_ }
"--- adb echo ---"
$e = & "$ld\ldconsole.exe" adb --name rb1 --command "shell echo hello_adb" 2>&1
"adb_out=" + ($e -join ' | ')
"--- mirror reachability ---"
foreach ($u2 in 'https://apkpure.com','https://d.apkpure.com/b/APK/com.roblox.client?version=latest','https://www.apkmirror.com','https://play.google.com') {
    $code = & curl.exe -s -o NUL -w "%{http_code}" --noproxy '*' --max-time 15 -L $u2
    "  $u2 -> $code"
}
