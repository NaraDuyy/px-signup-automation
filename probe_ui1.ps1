$ErrorActionPreference = 'SilentlyContinue'
$a = 'C:\LDPlayer\LDPlayer9\adb.exe'
$d = '127.0.0.1:5557'
& $a -s $d shell uiautomator dump /sdcard/ui.xml 2>&1 | Select-Object -First 2 | ForEach-Object { "  " + $_ }
& $a -s $d pull /sdcard/ui.xml 'C:\px-signup\ui.xml' | Out-Null
"xml_bytes=" + (Get-Item 'C:\px-signup\ui.xml').Length
$xml = Get-Content 'C:\px-signup\ui.xml' -Raw
[regex]::Matches($xml, 'text="([^"]*)"[^>]*bounds="([^"]*)"') | ForEach-Object {
    $t = $_.Groups[1].Value; $b = $_.Groups[2].Value
    if ($t -ne '' ) { "  [" + $t + "] " + $b }
} | Select-Object -First 25
