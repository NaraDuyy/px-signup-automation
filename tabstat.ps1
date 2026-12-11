foreach ($s in 2, 3, 12) {
    "--- tab_$s ---"
    $p = "C:\px-signup\tab_$s.out"
    if (Test-Path $p) { Get-Content $p -Tail 6 } else { "missing" }
}
"--- procs ---"
$n = (Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'run_batch4|ld_signup' } | Measure-Object).Count
"running=$n"
"--- fleet tail ---"
Get-Content 'C:\px-signup\fleet.out' -Tail 3
