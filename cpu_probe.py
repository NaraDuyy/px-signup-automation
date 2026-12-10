import time, statistics
try:
    import psutil
except ImportError:
    raise SystemExit("no psutil")

vals = []
t0 = time.time()
while time.time() - t0 < 45:
    vals.append(psutil.cpu_percent(interval=0.5))
vals.sort()
n = len(vals)
over85 = sum(1 for v in vals if v >= 85)
over90 = sum(1 for v in vals if v >= 90)
print("samples=%d span=45s" % n)
print("min=%.0f p50=%.0f p90=%.0f p99=%.0f max=%.0f" %
      (vals[0], statistics.median(vals), vals[int(n * 0.9)], vals[int(n * 0.99)], vals[-1]))
print("samples_ge85=%d (%.0f%%)  samples_ge90=%d" % (over85, 100.0 * over85 / n, over90))
print("top5=%s" % [round(v) for v in vals[-5:]])
