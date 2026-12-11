param([int]$New = 31, [int]$Src = 2)
$ld = 'C:\LDPlayer\LDPlayer9\ldconsole.exe'
$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
$root = 'C:\LDPlayer\LDPlayer9\vms'
$srcDir = Join-Path $root "leidian$Src"
$newDir = Join-Path $root "leidian$New"
& $ld quit --index $Src 2>&1 | Out-Null
Start-Sleep -Seconds 10
if (Test-Path $newDir) { "newdir_exists"; exit 1 }
$r = robocopy $srcDir $newDir /E /NFL /NDL /NJH /NJS /R:1 /W:1
"robocopy_rc=$LASTEXITCODE"
$v = Join-Path $newDir 'leidian.vbox'
$raw = Get-Content $v -Raw
$raw = $raw -replace 'name="leidian' + $Src + '"', ('name="leidian' + $New + '"')
$raw = $raw -replace '00000000000' + $Src + '"', ('0000000000' + $New.ToString('X') + '"')
$raw = $raw -replace '00000000000' + $Src + '\}', ('0000000000' + $New.ToString('X') + '}')
$raw = $raw -replace '00000000000' + $Src + '<', ('0000000000' + $New.ToString('X') + '<')
Set-Content $v -Value $raw -Encoding UTF8
"uuid_lines=" + (($raw -split "`n" | Where-Object { $_ -match 'Machine uuid|data.vmdk' }) -join ' ; ').Trim()
$cfg = Get-Content (Join-Path $root "config\leidian$Src.config") -Raw
$cfg = $cfg -replace '"statusSettings\.playerName"\s*:\s*"[^"]*"', ('"statusSettings.playerName": "ld' + $New + '"')
Set-Content (Join-Path $root "config\leidian$New.config") -Value $cfg -Encoding ASCII
$list = & $ld list2 2>&1
$found = $list | Where-Object { $_ -match "\b$New\b" }
"listed=" + (($found -join ' | ').Trim())
Set-Content 'C:\px-signup\instances.txt' -Value $New -Encoding ASCII
& schtasks /end /tn px_cycle 2>&1 | Out-Null
Start-Sleep -Seconds 2
& schtasks /run /tn px_cycle 2>&1 | Out-Null
$port = 5555 + 2 * $New
$d = "127.0.0.1:$port"
$ok = $false
for ($t = 0; $t -lt 30; $t++) {
    Start-Sleep -Seconds 10
    & $adm connect $d 2>&1 | Out-Null
    if ((((& $adm -s $d shell getprop sys.boot_completed 2>&1) -join '').Trim()) -eq '1') { $ok = $true; break }
}
"boot=$ok port=$port"
if ($ok) {
    "dpi=" + (((& $adm -s $d shell getprop ro.sf.lcd_density 2>&1) -join '').Trim())
    "disp=" + (((& $adm -s $d shell dumpsys window displays 2>&1) | Where-Object { $_ -match 'cur=' } | Select-Object -First 1) -join ' ').Trim()
    & $adm -s $d shell monkey -p com.roblox.client -c android.intent.category.LAUNCHER 1 2>&1 | Out-Null
    Start-Sleep -Seconds 32
    & $adm -s $d shell screencap -p /sdcard/g.png 2>&1 | Out-Null
    & $adm -s $d pull /sdcard/g.png "C:\px-signup\shots\fc$New.png" 2>&1 | Out-Null
    Add-Type -AssemblyName System.Drawing
    $img = [System.Drawing.Image]::FromFile("C:\px-signup\shots\fc$New.png")
    "png=$($img.Width)x$($img.Height)"
    $img.Dispose()
}
