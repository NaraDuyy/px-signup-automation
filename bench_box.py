"""Same code, same specs: is the hardware actually equal?

CPU: tight integer/float loop, single thread -- exposes clock throttling or
hypervisor steal that spec sheets hide.
Disk: write + read a 256 MB file -- exposes slow or contended storage.
"""
import hashlib
import os
import time

TMP = os.path.join(os.environ.get("TEMP", "C:\\Windows\\Temp"), "bench_tmp.bin")


def cpu_bench(n=3_000_000):
    t0 = time.time()
    x = 0
    for i in range(n):
        x = (x * 31 + i) & 0xFFFFFFFF
    return time.time() - t0, x


def disk_bench(size_mb=256):
    chunk = os.urandom(1024 * 1024)
    t0 = time.time()
    with open(TMP, "wb") as fh:
        for _ in range(size_mb):
            fh.write(chunk)
        fh.flush()
        os.fsync(fh.fileno())
    w = time.time() - t0
    t0 = time.time()
    h = hashlib.sha256()
    with open(TMP, "rb") as fh:
        while True:
            b = fh.read(1024 * 1024)
            if not b:
                break
            h.update(b)
    r = time.time() - t0
    try:
        os.remove(TMP)
    except Exception:
        pass
    return w, r, size_mb


best = min(cpu_bench() [0] for _ in range(3))
worst = max(cpu_bench() [0] for _ in range(2))
w, r, mb = disk_bench()
print(f"cpu_loop_best={best:.3f}s cpu_loop_worst={worst:.3f}s "
      f"(lower is faster)")
print(f"disk_write_{mb}mb={w:.2f}s ({mb/w:.0f} MB/s) "
      f"disk_read_{mb}mb={r:.2f}s ({mb/r:.0f} MB/s)")
