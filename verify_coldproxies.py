"""Verify the ColdProxies plan API: read coldproxies.env, call a=info, report.

Prints the service details and never prints the API key. Run it after filling
coldproxies.env:

    python verify_coldproxies.py
    python verify_coldproxies.py proxies    # build proxy.txt from a=proxies
"""
import json
import os
import sys
import urllib.parse
import urllib.request

BASE = "https://members.coldproxy.com/newsysapi.php"
ENV = os.path.join(os.path.dirname(os.path.abspath(__file__)), "coldproxies.env")


def load_env(path):
    cfg = {}
    if not os.path.exists(path):
        return cfg
    for ln in open(path, encoding="utf-8", errors="replace"):
        ln = ln.strip()
        if not ln or ln.startswith("#") or "=" not in ln:
            continue
        k, v = ln.split("=", 1)
        cfg[k.strip()] = v.strip()
    return cfg


def call(cfg, action, **extra):
    q = {"id": cfg.get("SERVICE_ID", ""), "key": cfg.get("API_KEY", ""), "a": action}
    q.update(extra)
    url = BASE + "?" + urllib.parse.urlencode(q)
    with urllib.request.urlopen(url, timeout=40) as r:
        return json.loads(r.read().decode("utf-8", "replace"))


def main():
    cfg = load_env(ENV)
    missing = [k for k in ("SERVICE_ID", "API_KEY") if not cfg.get(k)]
    if missing:
        print("coldproxies.env is missing:", ", ".join(missing))
        print("fill it in, then run this again")
        return 2

    print(f"service_id={cfg['SERVICE_ID']}  key=[{len(cfg['API_KEY'])} chars, hidden]")
    try:
        d = call(cfg, "info")
    except Exception as e:
        print("request failed:", type(e).__name__, str(e)[:200])
        return 1

    print("status:", d.get("status"))
    if d.get("status") != "ok":
        print("message:", d.get("message"), "code:", d.get("code"))
        return 1

    for k in ("service", "product", "hostname", "server", "status", "user_ports",
              "ip_auth_ports", "max_ip_auth", "speed", "country", "renewal"):
        if k in d:
            v = d[k]
            if isinstance(v, (list, tuple)) and len(v) > 8:
                v = f"{v[:8]} ... ({len(v)} total)"
            print(f"{k:14s}= {v}")

    host = d.get("hostname") or d.get("server")
    if host and cfg.get("PROXY_USERNAME") and cfg.get("PROXY_PASSWORD"):
        port = 30000
        u = cfg["PROXY_USERNAME"]
        p = cfg["PROXY_PASSWORD"]
        print()
        print("quick proxy test (sticky US, 5m):")
        print(f"  http://{u}-country-us-session-481516-time-5m:{p}@{host}:{port}")
        print("  curl it against https://api.ipify.org?format=json to see the exit IP")
    return 0


if __name__ == "__main__":
    sys.exit(main())
