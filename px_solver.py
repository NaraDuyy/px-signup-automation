"""PerimeterX (HUMAN) cookie solver client.

YesCaptcha has no PerimeterX task type, and CapSolver's PX page is "Coming Soon",
so this speaks to the vendors that actually sell _px3 solves:

  capzy    POST https://api.capzy.ai/createTask         AntiPerimeterXTask   $3.00/1k  proxy required
  solvehub POST https://tiam.codes/v1/tasks             perimeterx           $1.50/1k  proxy required  (metered 2026-12-10: $0.0015 per solve)
  halva    POST https://halva.life/api/solve            PerimeterXProxyless  $0.50/1k  proxy optional
  halva_hold POST https://halva.life/api/solve          PerimeterXHoldProxyless $1.00/1k

PX clearance is IP-bound: solve through the same proxy the browser uses, or the
cookies are rejected. Every call here takes the proxy in `scheme://user:pass@host:port`
form and splits it per provider.

Usage:
    py -3 px_solver.py --self-test --provider capzy --proxy http://u:p@host:8080
    from px_solver import solve_px
"""

import argparse
import json
import os
import pathlib
import sys
import time
from urllib.parse import urlsplit

import requests

DEFAULT_URL = "https://www.roblox.com/createaccount"
DEFAULT_PX_APP_ID = "PXbf8PROpW"      # from collector-PXbf8PROpW.px-cloud.net


def load_env(*names):
    """Read KEY=VALUE lines from px.env / .env next to this file (existing env wins)."""
    here = os.path.dirname(os.path.abspath(__file__))
    for name in names or ("px.env", ".env"):
        path = os.path.join(here, name)
        if not os.path.isfile(path):
            continue
        try:
            with open(path, encoding="utf-8") as f:
                for line in f:
                    line = line.strip()
                    if not line or line.startswith("#") or "=" not in line:
                        continue
                    k, v = line.split("=", 1)
                    k, v = k.strip(), v.strip().strip('"').strip("'")
                    if k and v and not os.environ.get(k):
                        os.environ[k] = v
        except Exception:
            pass


load_env()


def parse_proxy(proxy):
    """http://user:pass@host:8080 -> dict(host, port, login, password, scheme)."""
    if not proxy:
        return {}
    if "://" not in proxy:
        proxy = "http://" + proxy
    parts = urlsplit(proxy)
    return {
        "scheme": parts.scheme or "http",
        "host": parts.hostname or "",
        "port": parts.port or 8080,
        "login": parts.username or "",
        "password": parts.password or "",
    }


def _post(url, payload, headers=None, timeout=60) -> tuple[int, dict]:
    r = requests.post(url, json=payload, headers=headers or {}, timeout=timeout)
    try:
        data = r.json()
    except Exception:
        return r.status_code, {"raw": r.text[:400]}
    return r.status_code, (data if isinstance(data, dict) else {"raw": data})


def _get(url, headers=None, timeout=60) -> tuple[int, dict]:
    r = requests.get(url, headers=headers or {}, timeout=timeout)
    try:
        data = r.json()
    except Exception:
        return r.status_code, {"raw": r.text[:400]}
    return r.status_code, (data if isinstance(data, dict) else {"raw": data})


def _norm(cookies, ua="", token=""):
    """Normalise a provider answer into {cookies:{name:value}, user_agent, token}."""
    out = {}
    if isinstance(cookies, dict):
        out = {k: v for k, v in cookies.items() if v}
    elif isinstance(cookies, list):
        for c in cookies:
            if isinstance(c, dict) and c.get("name"):
                out[c["name"]] = c.get("value", "")
    if not token:
        for name in ("_px3", "_px2", "_pxhd"):
            if out.get(name):
                token = out[name]
                break
    return {"cookies": out, "user_agent": ua, "token": token}


def solve_capzy(url, proxy, api_key, px_app_id, user_agent="", uuid="", pxhd="", timeout=120):
    p = parse_proxy(proxy)
    task = {
        "type": "AntiPerimeterXTask",
        "websiteURL": url,
        "pxAppId": px_app_id,
    }
    if user_agent:
        task["userAgent"] = user_agent
    if uuid:
        task["uuid"] = uuid
    if pxhd:
        task["_pxhd"] = pxhd
    if p:
        task.update({
            "proxyType": "http",
            "proxyAddress": p["host"],
            "proxyPort": str(p["port"]),
        })
        if p["login"]:
            task["proxyLogin"] = p["login"]
            task["proxyPassword"] = p["password"]

    status, data = _post("https://api.capzy.ai/createTask",
                         {"clientKey": api_key, "task": task})
    if data.get("errorId"):
        raise RuntimeError(f"capzy createTask: {data.get('errorCode')} "
                           f"{data.get('errorDescription')}")
    task_id = data.get("taskId")
    deadline = time.time() + timeout
    while time.time() < deadline:
        time.sleep(2)
        _, res = _post("https://api.capzy.ai/getTaskResult",
                       {"clientKey": api_key, "taskId": task_id})
        if res.get("errorId"):
            raise RuntimeError(f"capzy getTaskResult: {res.get('errorCode')} "
                               f"{res.get('errorDescription')}")
        if res.get("status") == "ready":
            sol = res.get("solution") or {}
            out = _norm(sol.get("cookies") or {}, sol.get("userAgent", ""), sol.get("token", ""))
            out["raw"] = sol
            return out
    raise TimeoutError("capzy: no solution within timeout")


def solve_solvehub(url, proxy, api_key, px_app_id, user_agent="", timeout=240):
    p = parse_proxy(proxy)
    if not p:
        raise ValueError("solvehub requires a proxy (PX tokens are IP-bound)")
    task = {
        "websiteURL": url,
        "websiteKey": px_app_id,
        "proxyType": "http",
        "proxyAddress": p["host"],
        "proxyPort": str(p["port"]),
    }
    if p["login"]:
        task["proxyLogin"] = p["login"]
        task["proxyPassword"] = p["password"]
    if user_agent:
        task["useragent"] = user_agent

    headers = {"Authorization": f"Bearer {api_key}",
               "Idempotency-Key": __import__("uuid").uuid4().hex}
    status, data = _post("https://www.tiam.codes/v1/tasks",
                         {"type": "perimeterx", "task": task}, headers=headers)
    if status >= 400 or data.get("error"):
        raise RuntimeError(f"solvehub create: HTTP {status} {str(data)[:200]}")
    task_id = data.get("id") or data.get("taskId") or (data.get("data") or {}).get("id")
    if not task_id:
        raise RuntimeError(f"solvehub: no task id in {str(data)[:200]}")

    deadline = time.time() + max(timeout, 240)
    while time.time() < deadline:
        time.sleep(2)
        _, res = _get(f"https://www.tiam.codes/v1/tasks/{task_id}", headers=headers)
        state = (res.get("status") or "").lower()
        if state in ("completed", "ready", "solved", "success"):
            sol = res.get("solution") or res.get("result") or {}
            return _norm(sol.get("cookies") or {},
                         sol.get("useragent") or sol.get("userAgent") or "",
                         sol.get("value") or sol.get("token") or "")
        if state in ("failed", "cancelled", "error"):
            raise RuntimeError(f"solvehub {state}: {str(res)[:200]}")
    raise TimeoutError("solvehub: no solution within timeout")


def solve_halva(url, proxy, api_key, px_app_id, user_agent="", pxhd="", hold=False,
                country="", timeout=120):
    """Halva: one blocking request, solution is an object of cookies + UA + client hints.

    Docs: PerimeterXProxyless lists `proxy` as REQUIRED despite the name, and the
    returned cookies are verified against roblox.com before being charged.
    """
    if not hold and not proxy:
        raise ValueError("halva PerimeterXProxyless requires a proxy (send the browser's own)")
    if hold:
        payload = {
            "key": api_key,
            "type": "PerimeterXHoldProxyless",
            "blockScript": f"https://client.px-cloud.net/{px_app_id}/captcha/captcha.js",
        }
    else:
        payload = {
            "key": api_key,
            "type": "PerimeterXProxyless",
            "websiteURL": url,
        }
        if pxhd:
            payload["pxhd"] = pxhd
        if country:
            payload["country"] = country.upper()
    if proxy:
        payload["proxy"] = proxy if "://" in proxy else "http://" + proxy

    status, data = _post("https://halva.life/api/solve", payload, timeout=timeout)
    if data.get("status") == "error":
        raise RuntimeError(f"halva: HTTP {status} {data.get('error')} {data.get('message', '')}")
    if status >= 400:
        raise RuntimeError(f"halva: HTTP {status} {str(data)[:160]}")
    sol = data.get("solution")
    if isinstance(sol, str):
        return {"cookies": {"_px3": sol}, "user_agent": user_agent, "token": sol,
                "headers": data.get("headers") or {}, "cost": data.get("cost")}
    sol = sol or {}
    out = _norm(sol.get("cookies") or {}, sol.get("userAgent", "") or sol.get("useragent", ""),
                sol.get("token", ""))
    out["headers"] = sol.get("headers") or {}
    out["cost"] = data.get("cost")
    out["raw"] = sol
    return out


def halva_balance(api_key):
    """GET /api/balance?key=... -> {'balance': float, 'currency': str}."""
    r = requests.get("https://halva.life/api/balance", params={"key": api_key}, timeout=25)
    return r.json()


PROVIDERS = {
    "capzy": solve_capzy,
    "solvehub": solve_solvehub,
    "halva": solve_halva,
}


def _env_file():
    """Keys may live in .env next to the scripts; read it lazily, once."""
    global _ENV_CACHE
    try:
        return _ENV_CACHE
    except NameError:
        pass
    d = {}
    try:
        for line in (pathlib.Path(__file__).parent / ".env").read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, _, v = line.partition("=")
                d[k.strip()] = v.strip()
    except Exception:
        pass
    _ENV_CACHE = d
    return d


def key_for(provider, api_key=""):
    """Per-vendor key: halva -> PX_SOLVER_KEY, solvehub -> SOLVEHUB_KEY, capzy -> CAPZY_KEY."""
    if api_key:
        return api_key
    names = {"halva": ("PX_SOLVER_KEY", "HALVA_KEY"),
             "solvehub": ("SOLVEHUB_KEY", "PX_SOLVEHUB_KEY"),
             "capzy": ("CAPZY_KEY", "PX_CAPZY_KEY")}.get(provider, ("PX_SOLVER_KEY",))
    envfile = _env_file()
    for n in names:
        v = os.environ.get(n) or envfile.get(n)
        if v:
            return v
    return ""


def solve_px(provider, url=DEFAULT_URL, proxy="", api_key="", px_app_id=DEFAULT_PX_APP_ID,
             user_agent="", uuid="", pxhd="", hold=False, country="", timeout=120):
    """Solve a PerimeterX challenge and return {'cookies':..., 'user_agent':..., 'token':...}."""
    names = [p.strip() for p in str(provider).split(",") if p.strip()]
    if not names:
        raise ValueError("no provider given")
    errors = []
    for name in names:
        key = key_for(name, api_key)
        if not key:
            errors.append(f"{name}: no API key")
            continue
        try:
            if name == "halva":
                return solve_halva(url, proxy, key, px_app_id, user_agent, pxhd,
                                   hold, country, timeout)
            fn = PROVIDERS.get(name)
            if not fn:
                raise ValueError(f"unknown provider {name!r}; choose from {sorted(PROVIDERS)}")
            return (fn(url, proxy, key, px_app_id, user_agent, timeout)
                    if name == "solvehub"
                    else fn(url, proxy, key, px_app_id, user_agent, uuid, pxhd, timeout))
        except Exception as exc:
            errors.append(f"{name}: {type(exc).__name__}: {str(exc)[:70]}")
    raise RuntimeError("all providers failed -> " + " | ".join(errors))


def main():
    p = argparse.ArgumentParser(description="PerimeterX cookie solver (Capzy / SolveHub / Halva)")
    p.add_argument("--provider", default=os.environ.get("PX_SOLVER_PROVIDER", "capzy"),
                   choices=["capzy", "solvehub", "halva"])
    p.add_argument("--url", default=DEFAULT_URL)
    p.add_argument("--pxappid", default=DEFAULT_PX_APP_ID)
    p.add_argument("--proxy", default=os.environ.get("PX_SOLVER_PROXY", ""),
                   help="http://user:pass@host:port -- use the browser's own proxy")
    p.add_argument("--key", default=os.environ.get("PX_SOLVER_KEY", ""))
    p.add_argument("--hold", action="store_true", help="halva: solve a press-and-hold widget")
    p.add_argument("--self-test", action="store_true",
                   help="call the live API and print the outcome (needs a key)")
    a = p.parse_args()

    if a.self_test:
        print(f"provider : {a.provider}")
        print(f"url      : {a.url}")
        print(f"pxAppId  : {a.pxappid}")
        print(f"proxy    : {'set' if a.proxy else 'none'}")
        print(f"key      : {'set' if a.key else 'MISSING'}")
        if not a.key:
            print("\nAdd a key first (env PX_SOLVER_KEY or --key).")
            return 2
        t0 = time.time()
        try:
            out = solve_px(a.provider, a.url, a.proxy, a.key, a.pxappid, hold=a.hold)
        except Exception as e:
            print(f"\nFAILED: {type(e).__name__}: {e}")
            return 1
        names = sorted(out["cookies"])
        print(f"\nOK in {time.time() - t0:.1f}s")
        print(f"cookies  : {names}")
        print(f"user-agent: {out['user_agent'][:70] or '(none)'}")
        if out.get("token"):
            print(f"token    : {out['token'][:12]}... ({len(out['token'])} chars)")
        return 0

    out = solve_px(a.provider, a.url, a.proxy, a.key or None, a.pxappid, hold=a.hold)
    print(json.dumps({k: v for k, v in out.items() if k != "raw"}, indent=2)[:800])


if __name__ == "__main__":
    sys.exit(main())
