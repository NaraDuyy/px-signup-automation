import pathlib

p = pathlib.Path("cdp_vs_os_report.md")
t = p.read_text(encoding="utf-8")
extra = """
## What the "other" bucket actually was

Inspected directly (slot 4, attempt 1). The driver log ends with:

```
requests.exceptions.ConnectionError: HTTPConnectionPool(host='127.0.0.1', port=9244):
Max retries exceeded ... [WinError 10061] No connection could be made because the
target machine actively refused it
```

The WebView2 host died between boot and attach — the CDP endpoint was gone. That is
infrastructure, not detection. Re-bucketing:

| bucket | count | share |
|---|---|---|
| infrastructure (cdp_dead + mint_failed + host_gone/other) | **18 / 24** | **75%** |
| submit did not answer in 30 s (no_answer_submit) | 4 / 24 | 17% |
| explicit Roblox refusal (refusal_unknown / px_puzzle) | 1 / 24 | 4% |
| created | 1 / 24 | 4% |

So on this 4-core / 8 GB VM, **three quarters of the losses were the browser or the
mint dying**, not Roblox rejecting the synthetic input.
"""
if "What the \"other\" bucket actually was" not in t:
    t = t.rstrip() + "\n" + extra
p.write_text(t, encoding="utf-8")
print(t[-1200:])
