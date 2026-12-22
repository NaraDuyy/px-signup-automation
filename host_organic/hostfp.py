import json
import os
import shutil
import subprocess
import sys
import time

sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2")
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
URL = "https://www.roblox.com/createaccount"
prof = r"C:\Users\ADMIN\wv2prof\hostfp"
if os.path.isdir(prof):
    shutil.rmtree(prof, ignore_errors=True)

probe = open(r"C:\VMs\WV2\stage\pw\fp_probe.js", encoding="utf-8").read()

p = subprocess.Popen([CHROME, "--user-data-dir=" + prof, "--no-first-run",
                      "--no-default-browser-check", "--hide-crash-restore-bubble",
                      "--window-size=1280,900", "--window-position=40,40",
                      "--remote-debugging-port=9333", URL],
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

print("launched pid", p.pid, flush=True)
from cdp_input import CDP  # noqa: E402

out = {}
try:
    print("connecting", flush=True)
    c = CDP(9333, "roblox", 40)
    print("connected", flush=True)
    for k in range(6):
        t0 = time.time()
        ok = False
        print("wait", k, flush=True)
        while time.time() - t0 < 12:
            try:
                st = c.ev("document.readyState+'#'+(document.body?document.body.innerText.length:0)")
                rs, n = st.split("#")
                if rs == "complete" and int(n) > 150:
                    ok = True
                    break
            except Exception:
                pass
            time.sleep(0.6)
        if ok:
            break
        try:
            c.send("Page.reload")
        except Exception:
            pass
        time.sleep(2.5)
    time.sleep(1.5)
    v = c.ev(probe)
    out = json.loads(v) if isinstance(v, str) and v.startswith("{") else {"raw": str(v)[:300]}
except Exception as e:
    out = {"err": repr(e)[:200]}

with open(r"C:\VMs\WV2\stage\logs\hostfp.json", "w", encoding="utf-8") as f:
    json.dump(out, f, indent=1)

for k, val in out.items():
    print("%-8s %s" % (k, str(val)[:240]))

try:
    subprocess.run(["taskkill", "/f", "/pid", str(p.pid), "/t"], capture_output=True)
except Exception:
    pass
time.sleep(0.8)
shutil.rmtree(prof, ignore_errors=True)
print("HOSTFP_DONE")
