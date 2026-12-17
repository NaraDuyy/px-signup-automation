import os, json, time

# remove claim files that have no state record AND are older than 2 minutes
# (orphans from a crash / killed workers) without touching fresh in-flight claims
st = json.load(open(r"C:\px-signup\autojoin_state.json", encoding="utf-8"))
cl = r"C:\px-signup\claims"
cut = time.time() - 120
n = 0
if os.path.isdir(cl):
    for f in os.listdir(cl):
        p = os.path.join(cl, f)
        nm = f[:-6] if f.endswith(".claim") else f
        try:
            if nm not in st and os.path.getmtime(p) < cut:
                os.remove(p)
                n += 1
        except OSError:
            pass
print("removed", n)
