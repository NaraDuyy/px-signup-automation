import subprocess, re, time, collections

def ps(cmd):
    out = subprocess.run(["powershell", "-NoProfile", "-Command", cmd], capture_output=True)
    return out.stdout.decode("utf-8", "replace").replace("\r", "")

def snap():
    s = {}
    for l in ps("Get-Process chrome -ErrorAction SilentlyContinue | ForEach-Object { $_.Id.ToString() + '|' + $_.CPU }").splitlines():
        a, _, b = l.partition("|")
        if a.isdigit():
            try: s[a] = float(b)
            except: pass
    return s

cl = {}
for l in ps("Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'chrome.exe' } | ForEach-Object { $_.ProcessId.ToString() + '|' + $_.CommandLine }").splitlines():
    a, _, b = l.partition("|")
    cl[a] = b

s1 = snap(); time.sleep(12); s2 = snap()
g = collections.Counter(); tot = 0.0
for pid, c2 in s2.items():
    c1 = s1.get(pid, c2)
    d = max(0.0, c2 - c1) / 12.0
    tot += d
    m = re.search("prof.(w[0-9][0-9])", cl.get(pid, ""))
    g[("w" + m.group(1)) if m else "?"] += d
print("sample cores: %.1f of 72" % tot)
print(" ".join("%s=%.1f" % (k, g[k]) for k in sorted(g)))
