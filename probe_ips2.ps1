$ErrorActionPreference = 'SilentlyContinue'
$lines = Get-Content 'C:\px-signup\cdp_live.jsonl' -Tail 2000
$withIp = 0; $c = @{}; $last = @()
foreach ($l in $lines) {
    try {
        $d = $l | ConvertFrom-Json
        if ($d.ip) {
            $withIp++
            $k = (($d.ip -split '\.')[0..1] -join '.')
            $c[$k] = 1 + $c[$k]
            if ($last.Count -lt 6) { $last += ("    " + $d.kind + "  ip=" + $d.ip + "  ts=" + $d.ts) }
        }
    } catch {}
}
"records=2000 with_ip=$withIp"
"--- /16 distribution ---"
$c.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8 | ForEach-Object { "  " + $_.Key + " = " + $_.Value }
"--- newest with ip ---"
$last
"--- proxy env of fleet proc ---"
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | Where-Object { $_.CommandLine -match 'run_cdp_live' } | ForEach-Object { "  pid=" + $_.ProcessId }
(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings').ProxyServer
