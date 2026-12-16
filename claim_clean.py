import os, json
st = json.load(open(r"C:\px-signup\autojoin_state.json", encoding="utf-8"))
cl = r"C:\px-signup\claims"
if os.path.isdir(cl):
    for f in os.listdir(cl):
        nm = f[:-6] if f.endswith(".claim") else f
        if nm not in st:
            os.remove(os.path.join(cl, f)); print("orphan claim removed", nm)
print("claim cleanup done")
