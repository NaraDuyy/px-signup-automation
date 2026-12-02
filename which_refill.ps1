foreach ($n in 'WinCacheRefresh','WinCacheRebuild') {
    $t = Get-ScheduledTask -TaskName $n -ErrorAction SilentlyContinue
    if ($t) { "$n -> " + $t.Actions[0].Execute + " | " + $t.Actions[0].Arguments }
}
