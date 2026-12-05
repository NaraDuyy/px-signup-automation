$files = Get-ChildItem 'C:\px-signup\live_*_drv.log' -ErrorAction SilentlyContinue
"drv_logs=" + @($files).Count
$withAccount = 0
$withSaved = 0
$withHold = 0
$withError = 0
foreach ($f in $files) {
    $t = Get-Content $f.FullName -Raw -ErrorAction SilentlyContinue
    if ($t -match 'ACCOUNT CREATED') { $withAccount++ }
    if ($t -match 'saved \S+ to created\.txt') { $withSaved++ }
    if ($t -match 'press & hold|captcha|challenge') { $withHold++ }
    if ($t -match 'Traceback|Error') { $withError++ }
}
"drv_with_ACCOUNT_CREATED=$withAccount"
"drv_with_saved_line=$withSaved"
"drv_with_challenge_text=$withHold"
"drv_with_error_text=$withError"
