"""Single source of truth for the outbound proxy: proxy.txt.

Both the WebView2 host and the driver call this module, so the proxy is edited
in exactly one place: `proxy.txt` next to this file (one proxy per run; first
non-empty, non-# line wins). `WV2_PROXY` env is kept only as a fallback so old
commands keep working.

Accepted line formats (scheme optional, http only):

    host:port:user:pass          e.g. gate.example.com:8080:user:pass
    user:pass:host:port
    user:pass@host:port
    http://user:pass@host:port
    user:pass:port               (host taken from PROXY_HOST in .env)
    host:port                    (no auth, e.g. IP-whitelisted proxies)

Exposes:
    load()        -> dict(scheme, host, port, user, password, url)
    url()         -> ' http://user:pass@host:port'  (or 'http://host:port')
    server()      -> 'host:port'   (for --proxy-server)
    credentials() -> (user, password) or (None, None)
"""

import os
import pathlib
import re

HERE = pathlib.Path(__file__).parent
PROXY_FILE = HERE / "proxy.txt"
ACTIVE_FILE = HERE / "proxy.active"
_ENV_FILE = HERE / ".env"

_HOST_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9.\-]*$")
_IP_RE = re.compile(r"^\d{1,3}(\.\d{1,3}){3}$")


def _dotenv_host():
    host = os.environ.get("PROXY_HOST", "").strip()
    if host:
        return host
    if _ENV_FILE.exists():
        for line in _ENV_FILE.read_text(encoding="utf-8", errors="replace").splitlines():
            line = line.strip()
            if line.startswith("PROXY_HOST="):
                return line.split("=", 1)[1].strip()
    return ""


def _looks_host(p):
    return bool(_IP_RE.match(p) or (_HOST_RE.match(p) and "." in p))


def parse(line, host_hint=""):
    raw = line.strip()
    if not raw:
        raise ValueError("empty proxy line")
    scheme = "http"
    if "://" in raw:
        scheme, _, raw = raw.partition("://")

    if "@" in raw:                                   # user:pass@host:port
        cred, _, hostport = raw.rpartition("@")
        if ":" not in cred or ":" not in hostport:
            raise ValueError("bad user:pass@host:port line")
        user, password = cred.split(":", 1)
        host, _, port = hostport.rpartition(":")
        return _mk(scheme, host, port, user, password)

    parts = raw.split(":")
    if len(parts) == 4:                              # host:port:user:pass or user:pass:host:port
        a, b, c, d = parts
        if _looks_host(a) and b.isdigit():
            return _mk(scheme, a, b, c, d)
        if _looks_host(c) and d.isdigit():
            return _mk(scheme, c, d, a, b)
        raise ValueError(f"cannot tell host from '{a}:{b}:{c}:{d}' (use host:port:user:pass)")
    if len(parts) == 3:                              # user:pass:port (+PROXY_HOST) or host:port:user
        a, b, c = parts
        if c.isdigit() and _looks_host(a) and not _looks_host(b):
            return _mk(scheme, a, b, "", "")         # host:port (auth-less) was intended as 4 parts?
        if c.isdigit() and not _looks_host(a) and not _looks_host(b):
            if not host_hint:
                raise ValueError(
                    "proxy.txt line is user:pass:port but no host — add the gateway "
                    "as host:port:user:pass, or set PROXY_HOST=<host> in .env")
            return _mk(scheme, host_hint, c, a, b)
        raise ValueError("bad 3-field proxy line")
    if len(parts) == 2 and parts[1].isdigit():       # host:port
        return _mk(scheme, parts[0], parts[1], "", "")
    raise ValueError(f"unrecognised proxy line ({len(parts)} fields)")


def _mk(scheme, host, port, user, password):
    if not host or not str(port).isdigit():
        raise ValueError(f"bad host/port: {host!r}:{port!r}")
    return {"scheme": scheme, "host": host.strip(), "port": str(port).strip(),
            "user": user or "", "password": password or ""}


def load_all():
    """Every parseable line in proxy.txt, in file order."""
    cfgs = []
    if PROXY_FILE.exists():
        for line in PROXY_FILE.read_text(encoding="utf-8", errors="replace").splitlines():
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            try:
                cfgs.append(parse(line, _dotenv_host()))
            except ValueError:
                continue
    return cfgs


def write_proxy(cfg):
    """Pin one proxy as ACTIVE (proxy.active) without touching proxy.txt."""
    line = f"{cfg['host']}:{cfg['port']}:{cfg['user']}:{cfg['password']}"
    ACTIVE_FILE.write_text(line + "\n", encoding="utf-8")


def clear_active():
    if ACTIVE_FILE.exists():
        ACTIVE_FILE.unlink()


def load():
    """WV2_PROXY env > proxy.active > first proxy.txt line. Returns dict or None.

    The env wins so a parallel worker can pin its own exit (WV2_PROXY) without
    racing other instances over the shared proxy.active file.
    """
    env = os.environ.get("WV2_PROXY", "").strip()
    if env and ("@" in env or "://" in env):
        try:
            return parse(env, _dotenv_host())
        except ValueError:
            pass
    if ACTIVE_FILE.exists():
        for line in ACTIVE_FILE.read_text(encoding="utf-8", errors="replace").splitlines():
            line = line.strip()
            if line and not line.startswith("#"):
                try:
                    return parse(line, _dotenv_host())
                except ValueError:
                    break
    if PROXY_FILE.exists():
        for line in PROXY_FILE.read_text(encoding="utf-8", errors="replace").splitlines():
            line = line.strip()
            if line and not line.startswith("#"):
                return parse(line, _dotenv_host())
    env = os.environ.get("WV2_PROXY", "").strip()
    if env and "@" in env:
        return parse(env, _dotenv_host())
    return None


def url(cfg=None):
    cfg = cfg or load()
    if not cfg:
        return ""
    auth = f"{cfg['user']}:{cfg['password']}@" if cfg["user"] else ""
    return f"{cfg['scheme']}://{auth}{cfg['host']}:{cfg['port']}"


def server(cfg=None):
    cfg = cfg or load()
    return f"{cfg['host']}:{cfg['port']}" if cfg else ""


def credentials(cfg=None):
    cfg = cfg or load()
    return (cfg["user"], cfg["password"]) if cfg else (None, None)


if __name__ == "__main__":
    try:
        cfg = load()
        if not cfg:
            print("no proxy configured (proxy.txt empty and WV2_PROXY unset)")
        else:
            print("host:", cfg["host"][:4] + "***")
            print("port:", cfg["port"])
            print("user:", (cfg["user"][:4] + "***") if cfg["user"] else "<none>")
            print("pass:", "(set)" if cfg["password"] else "<none>")
            print("url :", url(cfg)[:10] + "…")
    except ValueError as e:
        print("PARSE ERROR:", e)
