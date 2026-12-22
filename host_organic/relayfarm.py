"""Host-side relay farm: expose the 10 new proxies on 127.0.0.1:8899..8908
so the VM (which may only reach 10.0.2.2 per its firewall allow rule)
can use them through the NAT host-loopback gateway.

Each relay is authproxy.py <port> <proxyhost:proxyport> <user>:<pass>.
"""
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
LOG = os.path.join(os.path.dirname(HERE), "logs", "hostrelay")
os.makedirs(LOG, exist_ok=True)
BASE_PORT = 8899


def main():
    lines = [l.strip() for l in open(os.path.join(HERE, "proxies_wv2_real.txt"), encoding="utf-8") if l.strip()]
    procs = []
    for i, l in enumerate(lines):
        p = l.split(":")
        port = BASE_PORT + i
        out = open(os.path.join(LOG, "relay_%d.log" % (i + 1)), "w", encoding="utf-8", errors="replace")
        pr = subprocess.Popen([sys.executable, os.path.join(HERE, "authproxy.py"),
                               str(port), "%s:%s" % (p[0], p[1]), "%s:%s" % (p[2], p[3])],
                              cwd=HERE, stdout=out, stderr=subprocess.STDOUT)
        procs.append(pr)
        print("relay #%d -> 127.0.0.1:%d -> %s:%s" % (i + 1, port, p[0], p[1]), flush=True)
    while True:
        time.sleep(300)
        for i, pr in enumerate(procs):
            if pr.poll() is not None:
                print("relay %d died rc=%s, restarting" % (i + 1, pr.returncode), flush=True)
                p = lines[i].split(":")
                out = open(os.path.join(LOG, "relay_%d.log" % (i + 1)), "a", encoding="utf-8", errors="replace")
                procs[i] = subprocess.Popen([sys.executable, os.path.join(HERE, "authproxy.py"),
                                             str(BASE_PORT + i), "%s:%s" % (p[0], p[1]),
                                             "%s:%s" % (p[2], p[3])],
                                            cwd=HERE, stdout=out, stderr=subprocess.STDOUT)


if __name__ == "__main__":
    main()
