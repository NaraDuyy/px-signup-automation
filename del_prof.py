import sys
import os
import shutil

p = os.path.join(os.environ.get("TEMP", ""), "wv2_live_07")
print("exists", os.path.isdir(p))
try:
    shutil.rmtree(p)
    print("removed OK")
except Exception as e:
    print("FAIL", type(e).__name__, str(e)[:200])
    # which file is holding it
    bad = 0
    for root, dirs, files in os.walk(p):
        for f in files:
            fp = os.path.join(root, f)
            try:
                os.remove(fp)
            except Exception:
                bad += 1
                if bad <= 3:
                    print("locked:", fp.replace(p, "..."), type(sys.exc_info()[1]).__name__)
    print("locked files:", bad)
