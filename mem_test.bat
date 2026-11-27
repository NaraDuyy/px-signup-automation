@echo off
cd /d C:\px-signup
set WV2_PORT=9299
set WV2_PROFILE=C:\px-signup\wv2_memtest
set WV2_EXTRA_ARGS=--renderer-process-limit=1 --process-per-site --js-flags=--max-old-space-size=256 --disable-gpu-compositing --disable-features=CalculateNativeWinOcclusion,BackForwardCache,Translate,MediaRouter --disk-cache-size=67108864
"C:\Program Files\Python313\python.exe" -u mem_probe.py > C:\px-signup\mem_test.log 2>&1
echo EXIT=%ERRORLEVEL% >> C:\px-signup\mem_test.log
