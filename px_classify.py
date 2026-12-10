"""Decide what a Roblox signup refusal actually is, before spending money on it.

The `rblx-challenge-metadata` header is base64 JSON. Two shapes matter:

  mode=CAPTCHA_MODE_INVALID, eligibleMethods=[]   -> a BLOCK. PX is not offering a
                                                     puzzle; no solver can help and
                                                     no browser signal changes it.
  eligibleMethods=[...] + a siteKey               -> a real challenge. Solvable, and
                                                     only here is paying justified.

Cost rule: never call a solver unless `solvable` is true. A paid solve against a
block is 100% waste — the token is issued, the server still refuses, and the
attempt burns the full hold timeout on top.

Nothing here prints credentials or cookies.
"""
import base64
import json
import re

BLOCK_MODES = {"CAPTCHA_MODE_INVALID", "CAPTCHA_MODE_UNKNOWN"}
BLOCKSCRIPT_RE = re.compile(r"https://captcha\.px-cdn\.net/[^\"'\s<>\\]+")


def blockscript(body=""):
    """The signed blockScript URL from a PX block page, or ''.

    Only a real block page carries ?a=&u=&v=&m=&b=&h=; `b`/`h` are an HMAC over the
    blocked request and cannot be synthesised, so this URL is the one artifact that
    makes a hold-specific solver (halva PerimeterXHoldProxyless) usable at all.
    Our flow normally gets a challenge widget and a JSON refusal instead, so seeing
    one of these is the signal that the door changed.
    """
    m = BLOCKSCRIPT_RE.search(body or "")
    return m.group(0) if m else ""

SOLVER_HINTS = {
    # challenge type -> (what to do first, what to buy if that fails)
    "captchav2": ("solve_token", "$1/1k token solve (solvehub/halva)"),
    "hold": ("press_first", "own humanised press at $0, then hold-solve $1/1k"),
    "interstitial": ("press_first", "$0 wait/press, then token solve"),
}


def _b64_json(value):
    if not value:
        return {}
    raw = value.strip()
    pad = raw + "=" * (-len(raw) % 4)
    for dec in (base64.urlsafe_b64decode, base64.b64decode):
        try:
            obj = json.loads(dec(pad).decode("utf-8", "replace"))
            if isinstance(obj, dict):
                return obj
        except Exception:
            continue
    return {}


def classify(headers, body="", status=0):
    """Return a decision dict for one signup response.

    headers: mapping (case-insensitive lookup done here) or None.
    Never raises; an unparseable header degrades to kind='unknown', solvable=None.
    """
    h = {}
    for k, v in (headers or {}).items():
        h[str(k).lower()] = v
    ctype = str(h.get("rblx-challenge-type") or "").strip()
    meta_raw = h.get("rblx-challenge-metadata") or ""
    meta = _b64_json(meta_raw)
    shared = meta.get("sharedParameters") or {}
    mode = str(meta.get("mode") or "").upper()
    eligible = shared.get("eligibleMethods")
    if eligible is None:
        eligible = []
    sitekey = ""
    for key in ("siteKey", "sitekey", "publicKey", "pxAppId"):
        if shared.get(key):
            sitekey = str(shared[key])
            break
    if not sitekey and meta.get("siteKey"):
        sitekey = str(meta["siteKey"])

    body_s = str(body or "")
    required = "Challenge is required" in body_s
    token_failed = "Token Validation Failed" in body_s

    if token_failed:
        kind, solvable = "csrf", None
    elif mode in BLOCK_MODES or (required and not eligible and not sitekey):
        kind, solvable = "block", False
    elif eligible or sitekey:
        kind, solvable = ("hold" if "hold" in ctype.lower() else
                          ("captcha" if ctype else "challenge")), True
    elif ctype:
        kind, solvable = "challenge_unverified", None
    elif status == 200:
        kind, solvable = "none", None
    else:
        kind, solvable = "unknown", None

    action, price_hint = SOLVER_HINTS.get(ctype.lower(), ("none", "n/a"))
    if kind == "block":
        action, price_hint = "abort_no_spend", "$0 - nothing to solve"
    elif kind == "csrf":
        action, price_hint = "retry_with_token", "$0"
    elif kind == "none":
        action, price_hint = "continue", "$0"

    return {
        "kind": kind,
        "solvable": solvable,
        "spend_ok": bool(solvable),
        "action": action,
        "price_hint": price_hint,
        "challenge_type": ctype,
        "mode": mode,
        "eligible": eligible,
        "sitekey": sitekey,
        "challenge_id": meta.get("challengeId") or h.get("rblx-challenge-id") or "",
        "should_analyze": shared.get("shouldAnalyze"),
        "native": shared.get("renderNativeChallenge"),
    }


# Live response captured through a datacenter exit on 2026-12-10.
SAMPLE_BLOCK = (
    "eyJjaGFsbGVuZ2VJZCI6InVzLWNlbnRyYWwtNGUxZDliZWQtMTJkNC00YzZiLWI3MDctNjNmZjUwNjU5ZjlkIiwg"
    "InJlZGVtcHRpb25Ub2tlbiI6IiIsICJzaGFyZWRQYXJhbWV0ZXJzIjp7InNob3VsZEFuYWx5emUiOmZhbHNlLCAi"
    "Z2VuZXJpY0NoYWxsZW5nZUlkIjoidXMtY2VudHJhbC00ZTFkOWJlZC0xMmQ0LTRjNmItYjcwNy02M2ZmNTA2NTlm"
    "OWQiLCAidXNlQ29udGludWVNb2RlIjpmYWxzZSwgInJlbmRlck5hdGl2ZUNoYWxsZW5nZSI6ZmFsc2UsICJkZWxh"
    "eVBhcmFtZXRlcnMiOm51bGwsICJlbGlnaWJsZU1ldGhvZHMiOltdfSwgIm1vZGUiOiJDQVBUQ0hBX01PREVfSU5W"
    "QUxJRCIsICJhY3Rpb25UeXBlIjoiQUNUSU9OX1RZUEVfV0VCX1NJR05VUCJ9"
)


if __name__ == "__main__":
    d = classify({"rblx-challenge-type": "captchav2",
                  "rblx-challenge-metadata": SAMPLE_BLOCK,
                  "rblx-challenge-id": "us-central-4e1d9bed"},
                 body='{"errors":[{"code":0,"message":"Challenge is required to authorize the request"}]}',
                 status=403)
    print(json.dumps(d, indent=2))
    assert d["kind"] == "block" and d["solvable"] is False and d["spend_ok"] is False
    print("\nOK: block detected -> $0 spend, abort at once")
