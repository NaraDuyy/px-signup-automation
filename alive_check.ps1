$log = 'C:\px-signup\e6.txt'
"start " + (Get-Date -Format 'HH:mm:ss') | Out-File $log -Encoding ascii
Add-Type -AssemblyName System.Drawing
$p = Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Select-Object -First 1
"responding=" + $p.Responding + " threads=" + $p.Threads.Count + " handles=" + $p.HandleCount | Out-File $log -Append -Encoding ascii
$c1 = $p.TotalProcessorTime.TotalSeconds
function ShotHash($path) {
    $b = New-Object Drawing.Bitmap 900, 700
    $g = [Drawing.Graphics]::FromImage($b)
    $g.CopyFromScreen(300, 260, 0, 0, $b.Size)
    $b.Save($path)
    $ms = New-Object System.IO.MemoryStream
    $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $b.Dispose()
    $ms.ToArray() | ForEach-Object { $_ } | Out-Null
    $h = ([System.BitConverter]::ToString([System.Security.Cryptography.SHA1]::Create().ComputeHash($ms.ToArray()))).Replace('-', '').Substring(0, 12)
    $ms.Dispose()
    return $h
}
$h1 = ShotHash 'C:\px-signup\p1.png'
Start-Sleep -Seconds 4
$h2 = ShotHash 'C:\px-signup\p2.png'
$c2 = $p.TotalProcessorTime.TotalSeconds
"cpu_delta_s=" + [Math]::Round($c2 - $c1, 2) | Out-File $log -Append -Encoding ascii
"paint_hash_1=" + $h1 | Out-File $log -Append -Encoding ascii
"paint_hash_2=" + $h2 | Out-File $log -Append -Encoding ascii
"paint_changed=" + ($h1 -ne $h2) | Out-File $log -Append -Encoding ascii
$dll = 'C:\Users\ADMIN\AppData\Local\Roblox\Versions\version-2366ba214ec740ca\RobloxPlayerBeta.dll'
"dll_mb=" + [Math]::Round((Get-Item $dll).Length/1MB, 1) | Out-File $log -Append -Encoding ascii
$sig = Select-String -Path $dll -Pattern 'https://www.roblox.com/createaccount','v2/signup','/v2/captcha' -Encoding utf8 -AllMatches -ErrorAction SilentlyContinue
"dll_string_hits=" + @($sig).Count | Out-File $log -Append -Encoding ascii
"done" | Out-File $log -Append -Encoding ascii
