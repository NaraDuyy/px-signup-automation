#!/bin/bash
cd "C:/Users/ADMIN/Desktop/roblox-account-checker" || exit 1
SSH="timeout 240 ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=15 -i $HOME/.ssh/dedicated_ed25519"
for h in 100.78.45.10 100.115.116.16; do
  echo "=== $h"
  $SSH ADMIN@$h 'findstr /C:"parity" C:\px-signup\run_cdp_live.py >nul && echo parity=YES || echo parity=NO' 2>/dev/null | tr -d '\r' | grep -a "parity="
  $SSH ADMIN@$h 'findstr /C:"WV2_SEED" C:\px-signup\run_cdp_live.py >nul && echo seedarg=YES || echo seedarg=NO' 2>/dev/null | tr -d '\r' | grep -a "seedarg="
  $SSH ADMIN@$h 'powershell -NoProfile -Command "(Get-FileHash C:\px-signup\run_cdp_live.py -Algorithm MD5).Hash.ToLower()"' 2>/dev/null | tr -d '\r' | grep -aE "^[0-9a-f]{32}"
  $SSH ADMIN@$h 'powershell -NoProfile -ExecutionPolicy Bypass -File C:\px-signup\restart_fleet.ps1' >/dev/null 2>&1
  echo "  restarted $(date +%H:%M:%S)"
  sleep 20
  $SSH ADMIN@$h 'powershell -NoProfile -Command "Get-Process python -ErrorAction SilentlyContinue | Measure-Object | Select-Object -ExpandProperty Count"' 2>/dev/null | tr -d '\r' | tail -1 | sed 's/^/  py_procs=/'
done
