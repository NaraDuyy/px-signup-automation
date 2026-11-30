"""Point the whole machine's HTTP stack at the local auth proxy (or revert).

The game client does not accept --proxy-server, so its WebLogin goes out on the
system route and its exit IP cannot match the ticket's. Setting WinINET +
WinHTTP to the local authproxy makes the client leave through the same exit the
ticket was minted on.

    python sys_proxy.py on <proxy_index>
    python sys_proxy.py off
"""
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
LISTEN = "127.0.0.1:8899"
REG = r"HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings"


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True, shell=False)
    return (r.returncode, (r.stdout or r.stderr).strip()[:160])


def off():
    run(["reg", "add", REG, "/v", "ProxyEnable", "/t", "REG_DWORD",
         "/d", "0", "/f"])
    print("winhttp:", run(["netsh", "winhttp", "reset", "proxy"])[1][:100])


def on(idx):
    lines = [l.strip() for l in (HERE / "proxy_live.txt").read_text(
        encoding="utf-8").splitlines() if l.strip()]
    if not lines:
        raise SystemExit("proxy_live.txt empty")
    parts = lines[idx % len(lines)].split(":")
    host, port, user, pw = parts[0], parts[1], parts[2], ":".join(parts[3:])
    # start the credential-injecting proxy (it forwards to the real gateway)
    subprocess.Popen([sys.executable, "authproxy.py", "8899",
                      "%s:%s" % (host, port), "%s:%s" % (user, pw)],
                     cwd=str(HERE),
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("authproxy started for line", idx % len(lines))
    run(["reg", "add", REG, "/v", "ProxyEnable", "/t", "REG_DWORD", "/d", "1", "/f"])
    run(["reg", "add", REG, "/v", "ProxyServer", "/t", "REG_SZ",
         "/d", LISTEN, "/f"])
    print("winhttp:", run(["netsh", "winhttp", "set", "proxy", LISTEN])[1][:100])
    # verify the route actually works
    r = subprocess.run(["curl", "-s", "-m", "20", "-x", "http://" + LISTEN,
                        "https://api.ipify.org"], capture_output=True, text=True)
    print("exit via proxy:", (r.stdout or r.stderr).strip()[:20])


if __name__ == "__main__":
    if sys.argv[1] == "on":
        on(int(sys.argv[2]) if len(sys.argv) > 2 else 0)
    else:
        off()
