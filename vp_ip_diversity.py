"""Does 'unlimited datacenter' mean unlimited distinct IPs?

Builds N sticky sessions with different session ids and counts how many distinct
exit IPs come back. If the pool is small/shared, unique << N.
"""
import collections
import concurrent.futures
import random
import re
import string

import requests

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)

N = 60


def one(i):
    sess = "".join(random.choices(string.ascii_lowercase + string.digits, k=8))
    line = f"http://{user}-geo-us-sess-{sess}-life-600:{pwd}@{host}:{port}"
    try:
        r = requests.get("https://api.ipify.org", proxies={"http": line, "https": line},
                         timeout=25)
        return r.text.strip() if r.ok else f"ERR{r.status_code}"
    except Exception as e:
        return f"EXC{type(e).__name__}"


with concurrent.futures.ThreadPoolExecutor(max_workers=15) as ex:
    out = list(ex.map(one, range(N)))

ips = [o for o in out if re.match(r"^\d+\.\d+\.\d+\.\d+$", o)]
errs = collections.Counter(o for o in out if not re.match(r"^\d+\.\d+\.\d+\.\d+$", o))
print(f"sessions={N} answered={len(ips)} distinct_ips={len(set(ips))}")
print("errors:", dict(errs))
subnets = collections.Counter(".".join(i.split(".")[:3]) for i in ips)
print("distinct /24:", len(subnets))
print("top /24:", subnets.most_common(5))
print("sample ips:", sorted(set(ips))[:8])
