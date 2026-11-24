"""Generate REAL 32-hex share links for the reserved trade servers.

Method (from AutoTrade Helper):
  1. PATCH /v1/vip-servers/{id} {"newJoinCode": true}  (CSRF handshake)
  2. GET  /v1/vip-servers/{id} -> link should be /share?code=<32 hex>&type=Server
  3. fallback: POST apis.roblox.com/sharelinks/v1/get-or-create-link
Only a link whose code matches ^[0-9a-f]{32}$ is accepted.

Never prints links or cookies.
"""
import json
import pathlib
import re
import sys

import requests

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import globalize_receivers as g  # noqa: E402

OUT = pathlib.Path(r"C:/Users/ADMIN/Desktop/Eldorado Uploader/eldorado/trade_servers.json")
SERVERS = {"RapidPuffin711": 5032204442,
           "RoyalBison2000": 5032204450,
           "ZestyOtter5076": 5032207843}
HEX32 = re.compile(r"^[0-9a-f]{32}$")


def code_of(link):
    m = re.search(r"[?&]code=([0-9a-zA-Z]+)", link or "")
    return m.group(1) if m else ""


def patch_new_code(sess, vip_id, hdr):
    url = f"https://games.roblox.com/v1/vip-servers/{vip_id}"
    r = sess.patch(url, headers=hdr, json={"newJoinCode": True}, timeout=30)
    if r.status_code == 403 and r.headers.get("x-csrf-token"):
        hdr = dict(hdr, **{"X-CSRF-TOKEN": r.headers["x-csrf-token"]})
        r = sess.patch(url, headers=hdr, json={"newJoinCode": True}, timeout=30)
    return r.status_code, hdr


def get_link(sess, vip_id, hdr):
    r = sess.get(f"https://games.roblox.com/v1/vip-servers/{vip_id}", headers=hdr, timeout=30)
    if r.status_code != 200:
        return ""
    return r.json().get("link") or ""


def sharelinks_fallback(sess, vip_id, hdr):
    url = "https://apis.roblox.com/sharelinks/v1/get-or-create-link"
    body = {"linkType": "Server", "linkId": str(vip_id)}
    r = sess.post(url, headers=hdr, json=body, timeout=30)
    if r.status_code == 403 and r.headers.get("x-csrf-token"):
        hdr = dict(hdr, **{"X-CSRF-TOKEN": r.headers["x-csrf-token"]})
        r = sess.post(url, headers=hdr, json=body, timeout=30)
    if r.status_code != 200:
        return "", f"HTTP {r.status_code}"
    d = r.json()
    return (d.get("shortUrl") or d.get("link") or ""), ""


def main():
    creds = g.load_creds()
    rows = json.loads(OUT.read_text(encoding="utf-8"))
    by_user = {r["username"]: r for r in rows}
    ok = 0
    for user, vid in SERVERS.items():
        rec = by_user.get(user)
        cookie = (creds.get(user) or {}).get("cookie")
        if not rec or not cookie:
            print(f"{user}: missing entry or cookie")
            continue
        sess = requests.Session()
        hdr = {"Cookie": ".ROBLOSECURITY=" + cookie}
        st, hdr = patch_new_code(sess, vid, hdr)
        link = get_link(sess, vid, hdr)
        method = "patch+get"
        if not HEX32.match(code_of(link)):
            link2, err = sharelinks_fallback(sess, vid, hdr)
            method = "sharelinks" if link2 else f"fallback failed ({err})"
            link = link2 or ""
        code = code_of(link)
        if HEX32.match(code):
            rec["shareLink"] = link
            rec["shareCodeLen"] = 32
            ok += 1
            print(f"{user}: PATCH {st} | got 32-hex via {method}")
        else:
            print(f"{user}: PATCH {st} | no 32-hex code (len {len(code)}) via {method}")
    OUT.write_text(json.dumps(rows, indent=1), encoding="utf-8")
    print(f"saved {ok}/3 real share links")


if __name__ == "__main__":
    main()
