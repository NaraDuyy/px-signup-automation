import re
import sys
from pathlib import Path

path = Path(sys.argv[1])
needles = [b"signup", b"createaccount", b"v2/signup", b"v1/signup", b"Roblox-Feature",
           b"X-CSRF", b"rbx-", b"WebView2", b"accountsettings", b"auth.roblox",
           b"apis.roblox", b"signupmetadata"]
data = path.read_bytes()
print("size_mb", round(len(data) / 1e6, 1))

seen = set()
for needle in needles:
    low = data.lower()
    start = 0
    shown = 0
    while shown < 6:
        i = low.find(needle, start)
        if i < 0:
            break
        start = i + 1
        # ascii window
        a = data[max(0, i - 90):i + 130]
        txt = re.sub(rb"[^\x20-\x7e]", b" ", a).decode("ascii", "replace")
        txt = re.sub(r"\s{2,}", " ", txt).strip()
        if len(txt) < 20:
            continue
        key = txt[:80]
        if key in seen:
            continue
        seen.add(key)
        print(f"[{needle.decode()}] {txt[:190]}")
        shown += 1

# utf-16-le pass for the most interesting needles
print("--- utf16 ---")
for needle in [b"s\x00i\x00g\x00n\x00u\x00p\x00", b"c\x00r\x00e\x00a\x00t\x00e\x00a\x00c\x00c\x00o\x00u\x00n\x00t\x00"]:
    low = data.lower()
    i = low.find(needle)
    n = 0
    while i >= 0 and n < 4:
        a = data[max(0, i - 160):i + 200]
        txt = a.decode("utf-16-le", "ignore")
        txt = re.sub(r"[^\x20-\x7e]", " ", txt)
        txt = re.sub(r"\s{2,}", " ", txt).strip()
        print(f"[u16] {txt[:190]}")
        i = low.find(needle, i + 1)
        n += 1
