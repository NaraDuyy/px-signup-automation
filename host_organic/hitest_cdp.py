"""hitest_cdp.py — validate the CDP transport on hitest.html (same text as the OS run)."""
import json
import subprocess
import sys
import time

sys.path.insert(0, r"C:\Users\ADMIN\rbxwv2")
from cdp_input import CDPInput

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
PROF = r"C:\Users\ADMIN\rbxwv2\hitest2"
PORT = 9422


def main():
    subprocess.Popen([CHROME, f"--user-data-dir={PROF}", f"--remote-debugging-port={PORT}",
                      "--no-first-run", "--no-default-browser-check",
                      "--window-size=1280,900",
                      "file:///C:/Users/ADMIN/rbxwv2/hitest.html"])
    ci = CDPInput(PORT, match="hitest")
    print("connected", ci.cdp.url()[:60], flush=True)
    for _ in range(40):
        if ci.cdp.ev("document.readyState") == "complete":
            break
        time.sleep(0.5)

    rects = json.loads(ci.cdp.ev(
        "JSON.stringify(['username','password'].map(id=>{const r=document.getElementById(id).getBoundingClientRect();"
        "return [r.x,r.y,r.width,r.height]}))"))
    print("rects", rects, flush=True)

    ux, uy, uw, uh = rects[0]
    ci.click_at(ux + uw / 2, uy + uh / 2)
    time.sleep(0.6)
    ci.type_human("NekoChan_2087", style="normal", p_typo=0.12, initial_pause=(0.5, 1.5))
    time.sleep(0.8)

    px, py, pw, ph = rects[1]
    ci.click_at(px + pw / 2, py + ph / 2)
    time.sleep(0.6)
    ci.type_human("SunnyBiscuit99", style="password", p_typo=0.08, initial_pause=(0.5, 1.5))
    time.sleep(1.0)

    print("values", ci.cdp.ev(
        "JSON.stringify({u:document.getElementById('username').value,"
        "plen:document.getElementById('password').value.length})"), flush=True)
    print("pointermoves", ci.cdp.ev("window.__pm"), flush=True)
    raw = ci.cdp.ev("JSON.stringify(window.__ev)")
    with open(r"C:\Users\ADMIN\rbxwv2\logs\hitest_ev_cdp.json", "w", encoding="utf-8") as f:
        f.write(raw or "[]")
    print("events saved", len(json.loads(raw or "[]")), flush=True)


if __name__ == "__main__":
    main()
