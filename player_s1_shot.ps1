Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
$exe = (Get-ChildItem 'C:\Program Files\Roblox\Versions\*\RobloxPlayerBeta.exe' -ErrorAction SilentlyContinue | Select-Object -First 1).FullName
Start-Process -FilePath $exe -ErrorAction SilentlyContinue
Start-Sleep -Seconds 30
Get-Process RobloxPlayerBeta -ErrorAction SilentlyContinue | ForEach-Object { "win=[" + $_.MainWindowTitle + "] pid=" + $_.Id + " mem_mb=" + [Math]::Round($_.WorkingSet64 / 1MB) }
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$b = New-Object Drawing.Bitmap 1920, 1080
$g = [Drawing.Graphics]::FromImage($b)
$g.CopyFromScreen(0, 0, 0, 0, $b.Size)
$b.Save('C:\px-signup\desk_s1.png')
$g.Dispose()
$b.Dispose()
"shot=ok"
