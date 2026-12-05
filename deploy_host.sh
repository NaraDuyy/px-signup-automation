#!/bin/bash
cd "C:/Users/ADMIN/Desktop/roblox-account-checker" || exit 1
SSH="timeout 240 ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=15 -i $HOME/.ssh/dedicated_ed25519"
LOCAL=$(md5sum webview2_host.py | cut -d' ' -f1)
echo "local webview2_host.py = $LOCAL"
for h in 100.78.45.10 100.115.116.16; do
  echo "=== $h"
  $SSH ADMIN@$h 'powershell -NoProfile -Command "Get-Process python,msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 5"' >/dev/null 2>&1
  timeout 200 scp -q -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=15 -i ~/.ssh/dedicated_ed25519 webview2_host.py ADMIN@$h:C:/px-signup/ && echo "  uploaded"
  $SSH ADMIN@$h 'powershell -NoProfile -Command "(Get-FileHash C:\px-signup\webview2_host.py -Algorithm MD5).Hash.ToLower()"' 2>/dev/null | tr -d '\r' | grep -aE "^[0-9a-f]{32}" | sed 's/^/  remote=/' | head -1
  $SSH ADMIN@$h 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\restart_fleet.ps1' >/dev/null 2>&1
  echo "  restarted $(date +%H:%M:%S)"
done
