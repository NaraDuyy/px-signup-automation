#!/usr/bin/env python3
"""Build a credential-free baseline bundle of the signup fleet code.

Run this on the LOCAL machine (the one holding the repo). It copies only the
files on CORE into handoff/bundle/, redacts anything that looks like a secret,
then refuses to finish if a secret survived.

    python sanitize.py            # build + verify
    python sanitize.py --check    # verify an existing bundle only
"""
import hashlib
import os
import re
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
BUNDLE = os.path.join(os.path.dirname(HERE), "bundle")

CORE = [
    "stealth_driver.py",
    "run_cdp_live.py",
    "webview2_host.py",
    "base_driver.py",
    "w32cdp.py",
    "proxy_config.py",
    "vp_refill.py",
    "cdp_loop.bat",
    "restart_clean.ps1",
    "buckets.py",
    "probe_alldays.py",
]

# (name, pattern, replacement) -- applied to every bundled file BEFORE scanning
REDACTIONS = [
    # credentials inside proxy URLs:  http://user:pass@host:port
    (re.compile(r"(https?://)[^\s/@:{}]+:[^\s/@{}+]+@"), r"\1USER:PASS@"),
    # well-known provider accounts seen in pool files
    (re.compile(r"narernmnw1"), "PROXY_USER"),
    (re.compile(r"2wwhvgcgzo"), "PROXY_PASS"),
    (re.compile(r"narersaahx"), "PROXY_USER_OLD"),
    (re.compile(r"dbanamijwt"), "PROXY_PASS_OLD"),
    # api keys
    (re.compile(r"sk-[A-Za-z0-9_\-]{16,}"), "REDACTED_API_KEY"),
    (re.compile(r"(?i)((?:tiam|halva|capsolver|funsolver|solvehub)[a-z_]*\s*[:=]\s*)"
                r"[\"'][^\"']{12,}[\"']"), r"\1\"REDACTED\""),
]

# anything matching one of these in the finished bundle fails the build.
# These match VALUES, not identifiers: a cookie *name* literal such as
# ".ROBLOSECURITY" is normal code, a 50-char token next to it is not.
SECRET_SCAN = [
    ("proxy credential", re.compile(r"://[^\s/@:{}]+:[^\s/@{}+]+@")),
    ("named credential", re.compile(r"narernmnw1|2wwhvgcgzo|narersaahx|dbanamijwt")),
    ("api key", re.compile(r"sk-[A-Za-z0-9_\-]{16,}")),
    ("roblosecurity value", re.compile(r"(?i)roblosecurity[^=\n]{0,20}[=:]\s*[\"'][A-Za-z0-9%_\-]{40,}")),
    ("private key", re.compile(r"BEGIN (?:OPENSSH|RSA|EC) PRIVATE KEY")),
    ("jwt", re.compile(r"eyJ[A-Za-z0-9_\-]{10,}\.eyJ")),
]

TEXT_EXT = {".py", ".bat", ".ps1", ".vbs", ".md", ".txt", ".json", ".cfg", ".ini"}


def redact(text):
    for pat, rep in REDACTIONS:
        text = pat.sub(rep, text)
    return text


def build():
    if os.path.isdir(BUNDLE):
        shutil.rmtree(BUNDLE)
    os.makedirs(BUNDLE)
    missing = []
    for name in CORE:
        src = os.path.join(REPO, name)
        if not os.path.isfile(src):
            src = os.path.join(os.path.dirname(HERE), name)   # handoff-local override (scrubbed copy)
        if not os.path.isfile(src):
            missing.append(name)
            continue
        with open(src, "r", encoding="utf-8", errors="replace") as fh:
            body = fh.read()
        with open(os.path.join(BUNDLE, name), "w", encoding="utf-8") as fh:
            fh.write(redact(body))
    with open(os.path.join(BUNDLE, "requirements.txt"), "w", encoding="utf-8") as fh:
        fh.write("pythonnet>=3.0\nrequests>=2.31\nwebsocket-client>=1.6\n")
    with open(os.path.join(BUNDLE, "BASELINE-NOTE.txt"), "w", encoding="utf-8") as fh:
        fh.write(
            "This is a pristine, credential-free copy of the fleet code as handed\n"
            "over. Do not run it in place. Work in C:\\px-signup and diff against\n"
            "this tree when you need to see what changed.\n\n"
            "proxy.txt, created.txt, result logs and the .exe/.dll interop assets\n"
            "are deliberately NOT included. They live on the host only.\n"
        )
    if missing:
        print(f"WARNING: not found in repo: {', '.join(missing)}")
    return missing


def manifest():
    lines = []
    for root, _, files in os.walk(BUNDLE):
        for f in sorted(files):
            p = os.path.join(root, f)
            rel = os.path.relpath(p, BUNDLE).replace("\\", "/")
            with open(p, "rb") as fh:
                lines.append(f"{hashlib.sha256(fh.read()).hexdigest()}  {rel}")
    with open(os.path.join(HERE, "MANIFEST.sha256"), "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(sorted(lines)) + "\n")
    return len(lines)


def check():
    hits = []
    for root, _, files in os.walk(BUNDLE):
        for f in files:
            p = os.path.join(root, f)
            if os.path.splitext(f)[1].lower() not in TEXT_EXT:
                continue
            with open(p, "r", encoding="utf-8", errors="replace") as fh:
                text = fh.read()
            for label, pat in SECRET_SCAN:
                for m in pat.finditer(text):
                    frag = m.group(0)
                    low = frag.lower()
                    # templates, redacted forms and docstring placeholders are not secrets
                    if "{" in frag or "user:pass" in low or "redacted" in low:
                        continue
                    line = text[:m.start()].count("\n") + 1
                    hits.append(f"{os.path.relpath(p, BUNDLE)}:{line}  {label}")
    return hits


def main():
    if "--check" not in sys.argv:
        build()
        n = manifest()
        print(f"bundle built: {n} files, manifest written")
    hits = check()
    if hits:
        print(f"REFUSING: {len(hits)} secret(s) survived redaction:")
        for h in hits[:20]:
            print("  " + h)
        return 1
    print("secret scan: clean")
    return 0


if __name__ == "__main__":
    sys.exit(main())
