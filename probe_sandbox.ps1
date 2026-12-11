$ErrorActionPreference = 'SilentlyContinue'
"--- private keys in sandbox profile ---"
Get-ChildItem 'C:\Users\ADMIN\.ssh' -File | ForEach-Object { "  " + $_.Name + "  " + $_.Length }
"--- does sandbox hold our key? ---"
foreach ($k in @('dedicated_ed25519','id_ed25519','questlane_tracker_pc')) {
  "  $k present=" + (Test-Path "C:\Users\ADMIN\.ssh\$k")
}
"--- ssh config hosts ---"
if (Test-Path 'C:\Users\ADMIN\.ssh\config') { Select-String -Path 'C:\Users\ADMIN\.ssh\config' -Pattern '^Host ' | ForEach-Object { "  " + $_.Line } }
"--- pythonnet / webview2 ---"
& 'C:\Program Files\Python313\python.exe' -c "import pythonnet, sys; print('pythonnet', pythonnet.__version__)"
"webview2_runtime=" + ((Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}' -Name pv).pv)
"--- code dir ---"
Get-ChildItem 'C:\px-signup' -File | Where-Object { $_.Extension -in '.py','.bat','.ps1','.vbs' } | Measure-Object | ForEach-Object { "  code_files=" + $_.Count }
"git=" + (Test-Path 'C:\px-signup\.git')
"--- tailscale ip ---"
& tailscale ip -4 2>$null
