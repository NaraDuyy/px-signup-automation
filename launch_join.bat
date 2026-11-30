@echo off
powershell -NoProfile -Command "$l = (Get-Content C:\px-signup\join_link.txt -Raw).Trim(); if ($l.Length -gt 40) { Start-Process $l; echo LINK_LAUNCHED } else { echo LINK_MISSING }"
