"""The literal text behind cdp_dead and host_gone, plus how they were counted."""
import re

txt = open("cdp_live.log", errors="ignore").read()
lines = txt.splitlines()

def show(pat, tag, n=4, ctx=1):
    hits = [(i, l) for i, l in enumerate(lines) if re.search(pat, l)]
    print(f"[{tag}] hits={len(hits)}")
    for i, l in hits[-n:]:
        for j in range(max(0, i - ctx), i + 1):
            print("   ", lines[j][:260])

show(r"\[cdp\]", "cdp_rpc_fail", 5)
show(r"host did not boot", "host_did_not_boot", 3)
show(r"Max retries exceeded", "max_retries", 2)
show(r"ConnectionError", "connection_error", 2)
show(r"WebSocket|WinError|timed out|TimeoutError|ConnectionClosed",
     "socket_errors", 4)
print("=== how host_gone was counted (substring match)")
bad = [l for l in lines if "10061" in l and "host_gone" not in l]
print("lines_containing_10061:", len(bad))
for l in bad[-3:]:
    print("   ", l[:200])
