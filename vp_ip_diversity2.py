"""How many DISTINCT exit IPs do we get when we ask for N sessions at once?

Unlimited-plan question: if 200 sessions yield ~200 distinct IPs, adding lines
is a real lever (each IP then creates fewer accounts/hour). If they collapse to
a small set, the pool is shallow no matter how many sessions we open.
"""
import collections
import concurrent.futures
import random
import re
import string
import sys

import requests

N = int(sys.argv[1]) if len(sys.argv) > 1 else 100
WORKERS = int(sys.argv[2]) if len(sys.argv) > 2 else 20

src = open("vp_refill.py", encoding="utf-8", errors="replace").read()
host = re.search(r'^HOST = "(.*)"', src, re.M).group(1)
port = re.search(r'^PORT = int\("(\d+)"\)', src, re.M).group(1)
user = re.search(r'^USER = "(.*)"', src, re.M).group(1)
pwd = re.search(r'^PWD = "(.*)"', src, re.M).group(1)


def one(_):
    sess = "".join(random.choices(string.ascii_lowercase + string.digits, k=10))
    line = f"http://{user}-geo-us-sess-{sess}-life-600:{pwd}@{host}:{port}"
    try:
        r = requests.get("https://api.ipify.org", proxies={"http": line, "https": line},
                         timeout=25)
        return r.text.strip() if r.ok else f"ERR{r.status_code}"
    except Exception as e:
        return f"EXC{type(e).__name__}"


with concurrent.futures.ThreadPoolExecutor(max_workers=WORKERS) as ex:
    out = list(ex.map(one, range(N)))

ips = [o for o in out if re.match(r"^\d+\.\d+\.\d+\.\d+$", o)]
errs = collections.Counter(o for o in out if not re.match(r"^\d+\.\d+\.\d+\.\d+$", o))
subnets = collections.Counter(".".join(i.split(".")[:3]) for i in ips)
print(f"sessions={N} answered={len(ips)} distinct_ips={len(set(ips))} "
      f"distinct_/24={len(subnets)}")
print("errors:", dict(errs))
print("top /24:", subnets.most_common(5))
