$ErrorActionPreference = 'SilentlyContinue'
$all = Get-Content 'C:\px-signup\cdp_live.log' -Tail 20000
# find the restart marker: the line announcing the fleet start
$idx = 0
for ($i = 0; $i -lt $all.Count; $i++) {
    if ($all[$i] -match 'self-healing CDP fleet') { $idx = $i }
}
"restart_marker_at_line=" + $idx + " of " + $all.Count
$pre = if ($idx -gt 0) { $all[0..($idx-1)] } else { @() }
$post = if ($idx -gt 0) { $all[$idx..($all.Count-1)] } else { $all }
"--- before restart (" + $pre.Count + " lines) ---"
"hostgone=" + (($pre | Select-String -SimpleMatch 'host_gone').Count)
"created=" + (($pre | Select-String -SimpleMatch 'CREATED').Count)
"pxhold=" + (($pre | Select-String -SimpleMatch 'px_hold').Count)
"--- after restart (" + $post.Count + " lines) ---"
"hostgone=" + (($post | Select-String -SimpleMatch 'host_gone').Count)
"created=" + (($post | Select-String -SimpleMatch 'CREATED').Count)
"pxhold=" + (($post | Select-String -SimpleMatch 'px_hold').Count)
"faithful=" + (($post | Select-String -SimpleMatch '[faithful]').Count)
