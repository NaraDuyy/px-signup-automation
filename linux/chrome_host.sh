#!/bin/bash
# Launch one headful Chrome window under Xvfb with CDP enabled, through the
# local auth injector. Usage: chrome_host.sh <slot> <local_proxy_port> <cdp_port>
set -u
SLOT=${1:-0}
LPORT=${2:-8899}
CDP=${3:-9222}
DISP=$((90 + SLOT))
PROFILE=/tmp/chr_${SLOT}_$$

mkdir -p "$PROFILE"

# virtual display
if ! pgrep -f "Xvfb :${DISP}" >/dev/null 2>&1; then
  Xvfb :"${DISP}" -screen 0 1280x800x24 -nolisten tcp >/tmp/xvfb_${SLOT}.log 2>&1 &
  sleep 1
fi

export DISPLAY=":${DISP}"
google-chrome-stable \
  --remote-debugging-port="${CDP}" \
  --remote-allow-origins='*' \
  --user-data-dir="${PROFILE}" \
  --proxy-server="http://127.0.0.1:${LPORT}" \
  --no-first-run --no-default-browser-check \
  --disable-features=Translate,OptimizationHints \
  --window-size=1280,800 \
  --window-position=0,0 \
  about:blank >/tmp/chrome_${SLOT}.log 2>&1 &

for i in $(seq 1 60); do
  if curl -s -m 1 "http://127.0.0.1:${CDP}/json/version" >/dev/null 2>&1; then
    echo "cdp_ready port=${CDP} display=:${DISP} profile=${PROFILE}"
    exit 0
  fi
  sleep 1
done
echo "cdp_timeout port=${CDP}"
exit 1
