#!/bin/bash
# Optimised Chrome launcher: shared Xvfb, memory-lean flags, per-window profile.
# Usage: chrome_opt2.sh <slot> <local_proxy_port> <cdp_port>
set -u
SLOT=${1:-0}
LPORT=${2:-8899}
CDP=${3:-9300}
DISP=99
PROFILE=/tmp/opt_${SLOT}

mkdir -p "$PROFILE"
if ! pgrep -f "Xvfb :${DISP}" >/dev/null 2>&1; then
  Xvfb :"${DISP}" -screen 0 1600x1000x24 -nolisten tcp -dpi 96 +extension GLX \
       >/tmp/xvfb_${DISP}.log 2>&1 &
  sleep 1.5
fi
export DISPLAY=":${DISP}"

google-chrome-stable \
  --remote-debugging-port="${CDP}" \
  --remote-allow-origins='*' \
  --user-data-dir="${PROFILE}" \
  --proxy-server="http://127.0.0.1:${LPORT}" \
  --no-first-run --no-default-browser-check --noerrdialogs \
  --disable-background-networking \
  --disable-component-update \
  --disable-sync \
  --disable-breakpad \
  --disable-crash-reporter \
  --disable-dev-shm-usage \
  --use-gl=swiftshader \
  --enable-unsafe-swiftshader \
  --disable-features=Translate,OptimizationHints,MediaRouter,InterestFeedContentSuggestions \
  --disable-domain-reliability \
  --metrics-recording-only \
  --process-per-site \
  --renderer-process-limit=4 \
  --js-flags="--max-old-space-size=256" \
  --disk-cache-size=67108864 \
  --window-size=1280,800 --window-position=0,0 \
  about:blank >/tmp/chrome_opt_${SLOT}.log 2>&1 &

for i in $(seq 1 60); do
  if curl -s -m 1 "http://127.0.0.1:${CDP}/json/version" >/dev/null 2>&1; then
    echo "ready slot=${SLOT} cdp=${CDP}"
    exit 0
  fi
  sleep 1
done
echo "timeout slot=${SLOT}"
exit 1
