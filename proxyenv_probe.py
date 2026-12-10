import os, requests
for k in ("HTTP_PROXY","HTTPS_PROXY","ALL_PROXY","NO_PROXY","http_proxy","https_proxy","all_proxy","no_proxy"):
    if os.environ.get(k):
        print(f"{k}={os.environ[k]}")
print("--- default trust_env:")
try:
    r = requests.get("http://127.0.0.1:9240/json/list", timeout=3)
    print("status", r.status_code, len(r.text))
except Exception as e:
    print("FAIL", type(e).__name__, str(e)[:160])
print("--- trust_env=False:")
try:
    s = requests.Session(); s.trust_env = False
    r = s.get("http://127.0.0.1:9240/json/list", timeout=3)
    print("status", r.status_code, len(r.text))
except Exception as e:
    print("FAIL", type(e).__name__, str(e)[:160])
