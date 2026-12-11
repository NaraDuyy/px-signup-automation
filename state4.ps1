$adm = 'C:\LDPlayer\LDPlayer9\adb.exe'
"listening=" + (((Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -ge 5555 -and $_.LocalPort -le 5600 } | Select-Object -ExpandProperty LocalPort | Sort-Object) -join ','))
"boxes=" + ((Get-Process Ld9BoxHeadless -ErrorAction SilentlyContinue | Measure-Object).Count)
foreach ($p in 5565, 5567, 5577) {
    $r = ((& $adm -s "127.0.0.1:$p" shell getprop sys.boot_completed 2>&1) -join '').Trim()
    "probe_$p=$r"
}
"batch1=" + (((Get-Content 'C:\px-signup\batch_18080.log' -Tail 3) -join ' | '))
"batch2=" + (((Get-Content 'C:\px-signup\batch_18081.log' -Tail 3) -join ' | '))
"signup_tail=" + (((Get-Content 'C:\px-signup\ld_signup.log' -Tail 4) -join ' | '))
