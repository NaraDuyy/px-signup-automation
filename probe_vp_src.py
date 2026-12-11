import re

for name in ("vp_refill.py", "vp_line.py"):
    p = r"C:\px-signup\\" + name
    print("==== " + name + " ====")
    try:
        t = open(p, encoding="utf-8", errors="replace").read()
        t = re.sub(r"([A-Za-z0-9_\-]{24,})", "[TOKEN]", t)
        print(t[:3200])
    except Exception as e:
        print("ERR", e)
