$ErrorActionPreference = 'SilentlyContinue'
$out = 'C:\px-signup\q2.txt'
$l = @()
$l += "== python =="
Get-CimInstance Win32_Process -Filter "Name='python.exe'" | ForEach-Object { $l += ($_.ProcessId.ToString() + " :: " + $_.CommandLine) }
$l += "== logon/boot tasks =="
Get-ScheduledTask | ForEach-Object {
    $t = $_
    foreach ($tr in $t.Triggers) {
        if ($tr.CimClass.CimClassName -match 'Logon|Boot') { $l += ($t.TaskName + " [" + $t.State + "] " + $tr.CimClass.CimClassName) }
    }
}
$l += "== xna =="
Get-PnpDevice -Class XnaComposite | ForEach-Object { $l += ($_.Status + " " + $_.InstanceId) }
$l += "== roblox =="
Get-Process RobloxPlayerBeta | ForEach-Object { $l += ($_.Id.ToString() + " start=" + $_.StartTime.ToString('HH:mm:ss')) }
$l | Out-File $out -Encoding ascii
