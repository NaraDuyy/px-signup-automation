import socket

import requests

for h in ("na-dc.vaultproxies.com",):
    try:
        ip = socket.gethostbyname(h)
        print(f"{h} -> {ip}")
    except Exception as e:
        print(f"{h} DNS_FAIL {e}")
        continue
    try:
        s = socket.create_connection((h, 10808), timeout=12)
        print("tcp 10808 OK")
        s.close()
    except Exception as e:
        print(f"tcp 10808 FAIL {type(e).__name__}")

rows = [l.strip() for l in open(r"C:\px-signup\proxy_vault.txt", encoding="utf-8", errors="replace") if l.strip()]
if rows:
    p = rows[0]
    try:
        r = requests.get("https://api.ipify.org", proxies={"http": p, "https": p}, timeout=20)
        print("old_line exit=", r.text.strip()[:20])
    except Exception as e:
        print("old_line FAIL", type(e).__name__)
