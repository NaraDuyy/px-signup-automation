$ErrorActionPreference = 'Continue'
$out = 'C:\px-signup\int_uninstall.txt'
$lines = @()
$inst = 'C:\px-signup\Int\command line installer\install-interception.exe'
if (Test-Path $inst) {
    $p = Start-Process -FilePath $inst -ArgumentList '/uninstall' -Wait -PassThru -NoNewWindow -RedirectStandardOutput 'C:\px-signup\int_un_out.txt' -RedirectStandardError 'C:\px-signup\int_un_err.txt'
    $lines += "exit=" + $p.ExitCode
    if (Test-Path 'C:\px-signup\int_un_out.txt') { $lines += (Get-Content 'C:\px-signup\int_un_out.txt' -Tail 10) }
    if (Test-Path 'C:\px-signup\int_un_err.txt') { $lines += (Get-Content 'C:\px-signup\int_un_err.txt' -Tail 10) }
} else { $lines += 'installer_missing' }
# belt and braces: strip our filters from the class keys
foreach ($g in @('{4D36E96B-E325-11CE-BFC1-08002BE10318}', '{4D36E96F-E325-11CE-BFC1-08002BE10318}')) {
    $key = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\' + $g
    $cur = (Get-ItemProperty $key -Name UpperFilters -ErrorAction SilentlyContinue).UpperFilters
    $lines += ("before " + $g + " = " + ($cur -join ','))
    $new = @($cur | Where-Object { $_ -notin @('keyboard', 'mouse') })
    if ($new.Count -eq 0) { $new = @(if ($g -like '*96B*') { 'kbdclass' } else { 'mouclass' }) }
    Set-ItemProperty $key -Name UpperFilters -Value $new -ErrorAction SilentlyContinue
    $after = (Get-ItemProperty $key -Name UpperFilters -ErrorAction SilentlyContinue).UpperFilters
    $lines += ("after  " + $g + " = " + ($after -join ','))
}
foreach ($n in @('keyboard', 'mouse')) {
    & sc.exe delete $n 2>&1 | Out-String | ForEach-Object { $lines += ("del " + $n + ": " + $_.Trim()) }
}
foreach ($f in @('keyboard.sys', 'mouse.sys')) {
    $p = Join-Path $env:SystemRoot ('System32\drivers\' + $f)
    if (Test-Path $p) {
        try { Remove-Item $p -Force -ErrorAction Stop; $lines += ("removed " + $f) } catch { $lines += ("keep " + $f + " (in use)") }
    }
}
$lines += 'final kbd/mouse services exist: ' + ((Get-Service -Name 'keyboard', 'mouse' -ErrorAction SilentlyContinue).Count)
$lines | Out-File $out -Encoding ascii
