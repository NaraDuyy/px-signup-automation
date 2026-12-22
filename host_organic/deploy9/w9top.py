import subprocess, time

def ps(cmd):
    out = subprocess.run(["powershell", "-NoProfile", "-Command", cmd], capture_output=True)
    return out.stdout.decode("utf-8", "replace").replace("\r", "")

def snap():
    d = {}
    for l in ps("Get-Process | ForEach-Object { $_.Id.ToString() + '|' + $_.ProcessName + '|' + $_.CPU }").splitlines():
        a, _, rest = l.partition("|")
        b, _, c = rest.partition("|")
        if a.isdigit() and c.strip():
            try: d[a] = (b, float(c))
            except: pass
    return d

s1 = snap(); time.sleep(8); s2 = snap()
rows = []
for pid, (name, c2) in s2.items():
    c1 = s1.get(pid, (name, c2))[1]
    rows.append((max(0.0, c2 - c1) / 8.0, name, pid))
rows.sort(reverse=True)
print("total cores used: %.1f of 72" % sum(r[0] for r in rows))
for r in rows[:12]:
    print("%.1f %s %s" % r)
