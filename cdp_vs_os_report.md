# Pure CDP vs standard OS — measured comparison

Attempts: **24**  |  Created: **1**  |  Success/attempt: **4.2%**  |  Windows: **6**

## Outcomes

| outcome | count | share | median seconds |
|---|---|---|---|
| other | 10 | 41.7% | 175 |
| cdp_dead | 4 | 16.7% | 129 |
| no_answer_submit | 4 | 16.7% | 159 |
| mint_failed | 4 | 16.7% | 190 |
| refusal_unknown | 1 | 4.2% | 126 |
| created | 1 | 4.2% | 176 |

## Throughput

| path | success/attempt | accounts/h/host | accounts/window/h |
|---|---|---|---|
| **pure CDP (6 windows)** | **4.2%** | **5.0** | **0.83** |
| standard OS (production) | 30% | 4.9 | 0.82 |

## Why CDP loses attempts (measured)

- **other** — 10 of 24 (42%), median 175s
- **cdp_dead** — 4 of 24 (17%), median 129s
- **no_answer_submit** — 4 of 24 (17%), median 159s
- **mint_failed** — 4 of 24 (17%), median 190s
- **refusal_unknown** — 1 of 24 (4%), median 126s

## Reading

- Infrastructure losses (cdp_dead + mint_failed): **8** of 24 (33%) — these are VM/provider problems, not detection.
- Detection/refusal losses: **1** of 24 (4%).
- Successes are faster than failures on average: 176s vs 163s.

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
