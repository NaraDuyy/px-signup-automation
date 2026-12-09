"""One-line diagnostic of the residential gateway: does it refuse auth or connect?"""
import requests

cfg = {}
with open(r"C:\px-signup\coldproxies.env", encoding="utf-8") as fh:
    for ln in fh:
        ln = ln.strip()
        if "=" in ln and not ln.startswith("#"):
            k, v = ln.split("=", 1)
            cfg[k.strip()] = v.strip()

gw = cfg.get("GATEWAY") or "gw-%s.coldproxy.com" % cfg["SERVICE_ID"]
port = cfg.get("PORT", "30000")
user = cfg["PROXY_USERNAME"] + "-country-us-session-123456789-time-5m"
pwd = cfg["PROXY_PASSWORD"]
url = f"http://{user}:{pwd}@{gw}:{port}"
print("gateway:", gw, "port:", port)
try:
    r = requests.get("https://www.roblox.com/createaccount", timeout=25,
                     proxies={"http": url, "https": url})
    print("status:", r.status_code, "bytes:", len(r.text))
except Exception as exc:
    msg = str(exc).replace(pwd, "***")[:200]
    print("error:", type(exc).__name__, msg)
