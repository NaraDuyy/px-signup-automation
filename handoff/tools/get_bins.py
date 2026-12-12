"""Download cloudflared + wstunnel on the sandbox (HTTPS only, no account)."""
import io
import os
import sys
import zipfile

import requests

DEST = r"C:\agent-work\bin"
os.makedirs(DEST, exist_ok=True)
S = requests.Session()
S.trust_env = False          # dead HTTP_PROXY is set machine-wide


def api(url):
    r = S.get(url, timeout=40, headers={"Accept": "application/vnd.github+json"})
    r.raise_for_status()
    return r.json()


def fetch(url, path):
    with S.get(url, timeout=300, stream=True) as r:
        r.raise_for_status()
        tmp = path + ".part"
        with open(tmp, "wb") as fh:
            for chunk in r.iter_content(1 << 16):
                fh.write(chunk)
        os.replace(tmp, path)
    return os.path.getsize(path)


def pick(rel, want):
    for a in rel.get("assets", []):
        if want in a["name"]:
            return a["name"], a["browser_download_url"]
    return None, None


def main():
    ok = True
    try:
        rel = api("https://api.github.com/repos/cloudflare/cloudflared/releases/latest")
        name, url = pick(rel, "windows-amd64.exe")
        print("cloudflared asset:", name)
        if url:
            print("  bytes:", fetch(url, os.path.join(DEST, "cloudflared.exe")))
        else:
            ok = False
    except Exception as e:
        print("cloudflared failed:", type(e).__name__, str(e)[:200])
        ok = False

    try:
        rel = api("https://api.github.com/repos/erebe/wstunnel/releases/latest")
        names = [a["name"] for a in rel.get("assets", [])]
        print("wstunnel assets:", [n for n in names if "windows" in n.lower()])
        name, url = pick(rel, "windows")
        if url:
            zpath = os.path.join(DEST, name)
            print("  bytes:", fetch(url, zpath))
            if name.endswith(".zip"):
                with zipfile.ZipFile(zpath) as z:
                    z.extractall(DEST)
                print("  extracted:", [n for n in z.namelist()])
        else:
            ok = False
    except Exception as e:
        print("wstunnel failed:", type(e).__name__, str(e)[:200])
        ok = False

    for f in sorted(os.listdir(DEST)):
        p = os.path.join(DEST, f)
        if os.path.isfile(p):
            print(f"  {f}  {os.path.getsize(p)}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
