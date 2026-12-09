"""Show what the signup submit actually answered, from the last part of the log."""
import re

p = r"C:\px-signup\cdp_live.log"
lines = open(p, encoding="utf-8", errors="replace").read().splitlines()[-1200:]
pats = ("refusal screen", "signup answered", "Unknown error", "unknown_error",
        "submit swallowed", "no answer", "px hold challenge")
hits = [ln for ln in lines if any(s.lower() in ln.lower() for s in pats)]
for ln in hits[-8:]:
    print(" ", ln.strip()[:150])
print("total hits in tail:", len(hits))
# also show the newest attempts block verbatim for one window
idx = [i for i, ln in enumerate(lines) if re.search(r"w\d+:\s+\w+\s+[\d.]+s", ln)]
if idx:
    print("--- last attempt lines:")
    for ln in lines[idx[-1] - 1: idx[-1] + 1]:
        print(" ", ln.strip()[:150])
