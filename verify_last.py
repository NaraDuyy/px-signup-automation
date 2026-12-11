import requests

line = open(r"C:\px-signup\ld_cookies.txt", encoding="utf-8").read().strip().splitlines()[-1]
user, tok = line.split("|", 1)
s = requests.Session()
s.trust_env = False
s.proxies = {"http": "http://127.0.0.1:18080", "https": "http://127.0.0.1:18080"}
r = s.get(
    "https://users.roblox.com/v1/users/authenticated",
    headers={"Cookie": ".ROBLOSECURITY=" + tok},
    timeout=30,
)
print("user=%s status=%s" % (user, r.status_code))
if r.status_code == 200:
    d = r.json()
    print("id=%s name=%s" % (d.get("id"), d.get("name")))
else:
    print(r.text[:120])
